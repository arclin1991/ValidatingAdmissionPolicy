# ValidatingAdmissionPolicy — 依 Namespace 限制 Image Registry

本專案以 Kubernetes **ValidatingAdmissionPolicy (VAP)** 驗證工作負載的容器映像檔，必須來自允許的私有 Registry（Harbor）。允許清單可依 **Namespace annotation** 覆寫，並支援 **Namespace 白名單豁免**。

## 需求

| 項目 | 說明 |
|------|------|
| Kubernetes | 1.26+（建議 1.28+） |
| 功能 | `ValidatingAdmissionPolicy` 已啟用 |
| 工具 | `kubectl` |

## 目錄結構

```
.
├── policies/
│   └── restrict-image-registry-by-namespace.yaml    # VAP 政策定義
├── bindings/
│   └── restrict-image-registry-by-namespace-binding.yaml
├── examples/
│   ├── namespaces/          # 測試用 Namespace（預設 / 自訂 registry）
│   └── restrict-registry/   # 通過與拒絕的 Pod、Deployment、Job 等範例
└── scripts/
    ├── apply-policy.ps1     # 套用政策與綁定
    └── test-policy.ps1      # 依序執行測試範例
```

## 政策行為說明

### 1. 檢查範圍

對以下資源的 **CREATE / UPDATE** 進行驗證：

| API Group | 資源 |
|-----------|------|
| `""` | `pods` |
| `apps` | `deployments`, `statefulsets`, `daemonsets`, `replicasets` |
| `batch` | `jobs`, `cronjobs` |

### 2. 映像檔格式規則

容器映像必須以 **`{registry}/`** 為前綴，且 `registry` 在允許清單內。

| 映像範例 | 結果（預設 namespace） |
|----------|------------------------|
| `harbor01.vks.lab/demo/nginx:1.25` | 通過 |
| `harbor01.vks.lab/demo/nginx` | 通過 |
| `docker.io/library/nginx:latest` | 拒絕 |
| `nginx:latest` | 拒絕（無 registry 前綴） |

### 3. 允許的 Registry 來源（優先順序）

```
Namespace 白名單豁免？
  └─ 是 → 不檢查
  └─ 否 → Namespace 有 annotation policy.vks.io/allowed-registries？
            └─ 是 → 使用 annotation 值（逗號分隔）
            └─ 否 → 使用預設 ["harbor01.vks.lab"]
```

### 4. Namespace 白名單（豁免）

以下 Namespace **不檢查** image registry（變數 `exemptNamespace`）：

- `kube-system`

### 5. Namespace 自訂 Registry

在 Namespace 加上 annotation 可覆寫允許清單：

```yaml
metadata:
  annotations:
    policy.vks.io/allowed-registries: "harbor02.vks.lab,harbor03.vks.lab"
```

> 多個 registry 以**逗號分隔，不要加空白**。

### 6. 驗證失敗訊息

| 資源類型 | message |
|----------|---------|
| Pod | `Pod image registry is not allowed in this namespace.` |
| Deployment 等 | `Workload image registry is not allowed in this namespace.` |
| Job | `Job image registry is not allowed in this namespace.` |
| CronJob | `CronJob image registry is not allowed in this namespace.` |

`failurePolicy: Fail` — 驗證器異常時會**拒絕**請求。

## 部署步驟

### 步驟 1：套用政策與綁定

```powershell
cd "C:\Users\linsh\OneDrive\Desktop\陸華\專案\第一銀行"
.\scripts\apply-policy.ps1
```

或手動：

```powershell
kubectl apply -f policies/restrict-image-registry-by-namespace.yaml
kubectl apply -f bindings/restrict-image-registry-by-namespace-binding.yaml
```

確認：

```powershell
kubectl get validatingadmissionpolicy restrict-image-registry-by-namespace
kubectl get validatingadmissionpolicybinding restrict-image-registry-by-namespace-binding
```

### 步驟 2：建立測試 Namespace

```powershell
kubectl apply -f examples/namespaces/
```

| Namespace | 說明 |
|-----------|------|
| `app-default-registry` | 無 annotation，使用預設 `harbor01.vks.lab` |
| `app-custom-registry` | annotation 允許 `harbor02.vks.lab`, `harbor03.vks.lab` |

### 步驟 3：執行測試

```powershell
.\scripts\test-policy.ps1
```

或手動逐一套用 `examples/restrict-registry/` 下的 YAML，觀察成功 / 失敗是否符合下表。

## 測試範例對照表

| 檔案 | 資源 | Namespace | 預期結果 |
|------|------|-----------|----------|
| `valid-pod.yaml` | Pod | `app-default-registry` | 成功 |
| `invalid-pod.yaml` | Pod | `app-default-registry` | 拒絕 |
| `valid-pod-custom-registry.yaml` | Pod | `app-custom-registry` | 成功 |
| `invalid-pod-custom-registry.yaml` | Pod | `app-custom-registry` | 拒絕 |
| `valid-deployment.yaml` | Deployment | `app-default-registry` | 成功 |
| `invalid-deployment.yaml` | Deployment | `app-default-registry` | 拒絕 |
| `valid-statefulset.yaml` | StatefulSet | `app-default-registry` | 成功 |
| `valid-daemonset.yaml` | DaemonSet | `app-default-registry` | 成功 |
| `invalid-replicaset.yaml` | ReplicaSet | `app-default-registry` | 拒絕 |
| `valid-job.yaml` | Job | `app-default-registry` | 成功 |
| `invalid-job.yaml` | Job | `app-default-registry` | 拒絕 |
| `valid-cronjob.yaml` | CronJob | `app-default-registry` | 成功 |
| `invalid-cronjob.yaml` | CronJob | `app-default-registry` | 拒絕 |
| `exempt-kube-system-pod.yaml` | Pod | `kube-system` | 成功（豁免） |

### 手動測試範例

```powershell
# 應成功
kubectl apply -f examples/restrict-registry/valid-pod.yaml

# 應失敗，例如：
# Error from server: ... Pod image registry is not allowed in this namespace.
kubectl apply -f examples/restrict-registry/invalid-pod.yaml
```

## 調整預設 Registry

編輯 `policies/restrict-image-registry-by-namespace.yaml` 中變數 `defaultRegistries`：

```yaml
- name: defaultRegistries
  expression: >
    ["harbor01.vks.lab"]
```

修改後重新套用：

```powershell
kubectl apply -f policies/restrict-image-registry-by-namespace.yaml
```

## 調整豁免 Namespace

編輯同檔案中變數 `exemptNamespace` 的陣列，例如加入 `kube-public`：

```yaml
["kube-system", "kube-public"].exists(ns, namespaceObject.metadata.name == ns)
```

## 生產環境建議

1. **先在測試叢集**驗證，確認現有工作負載映像皆符合 `registry/` 前綴規則。
2. 綁定目前套用到**所有 Namespace**（`namespaceSelector: {}`）。若需限縮範圍，可改為：

   ```yaml
   matchResources:
     namespaceSelector:
       matchExpressions:
         - key: kubernetes.io/metadata.name
           operator: NotIn
           values: ["kube-system", "kube-public"]
   ```

3. 為業務 Namespace 預先設定 `policy.vks.io/allowed-registries` annotation，避免誤用預設 registry。
4. 變更政策前先用 `kubectl apply --dry-run=server` 驗證。

## 清理

```powershell
kubectl delete -f examples/restrict-registry/ --ignore-not-found
kubectl delete -f examples/namespaces/ --ignore-not-found
kubectl delete -f bindings/restrict-image-registry-by-namespace-binding.yaml
kubectl delete -f policies/restrict-image-registry-by-namespace.yaml
```

## 參考文件

- [Validating Admission Policy](https://kubernetes.io/docs/reference/access-authn-authz/validating-admission-policy/)
- [CEL in Kubernetes](https://kubernetes.io/docs/reference/using-api/cel/)
