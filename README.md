# ValidatingAdmissionPolicy — Restrict Image Registry by Namespace

This project uses Kubernetes **ValidatingAdmissionPolicy (VAP)** to ensure workload container images come from allowed private registries (Harbor). The allow list can be overridden per **Namespace annotation**, with support for **Namespace exemption**.

## Prerequisites

| Item | Description |
|------|-------------|
| Kubernetes | 1.26+ (1.28+ recommended) |
| Feature | `ValidatingAdmissionPolicy` enabled |
| Tools | `git`, `kubectl`, `bash` |

## Clone the repository

```bash
git clone https://github.com/arclin1991/ValidatingAdmissionPolicy.git
cd ValidatingAdmissionPolicy
```

All commands below assume you are in the **repository root** (the directory that contains `policies/`, `bindings/`, and `examples/`).

## Directory layout

```
.
├── policies/
│   └── restrict-image-registry-by-namespace.yaml
├── bindings/
│   └── restrict-image-registry-by-namespace-binding.yaml
├── examples/
│   ├── namespaces/          # Test namespaces (default / custom registry)
│   └── restrict-registry/   # Pass and deny examples (Pod, Deployment, Job, …)
└── scripts/
    ├── apply-policy.sh      # Apply policy and binding
    └── test-policy.sh       # Run test manifests in order
```

## Policy behavior

### 1. Scope

Validates **CREATE** and **UPDATE** for:

| API Group | Resources |
|-----------|-----------|
| `""` | `pods` |
| `apps` | `deployments`, `statefulsets`, `daemonsets`, `replicasets` |
| `batch` | `jobs`, `cronjobs` |

### 2. Image format

Container images must start with **`{registry}/`**, where `registry` is in the allow list.

| Image example | Result (default namespace) |
|---------------|----------------------------|
| `harbor01.vks.lab/demo/nginx:1.25` | Allow |
| `harbor01.vks.lab/demo/nginx` | Allow |
| `docker.io/library/nginx:latest` | Deny |
| `nginx:latest` | Deny (no registry prefix) |

### 3. Allowed registries (priority)

```
Namespace exempt?
  └─ yes → skip check
  └─ no  → Namespace has annotation policy.vks.io/allowed-registries?
            └─ yes → use annotation value (comma-separated)
            └─ no  → use default ["harbor01.vks.lab"]
```

### 4. Exempt namespaces

These namespaces are **not** checked (`exemptNamespace`):

- `kube-system`

### 5. Per-namespace custom registries

Override the allow list on the Namespace:

```yaml
metadata:
  annotations:
    policy.vks.io/allowed-registries: "harbor02.vks.lab,harbor03.vks.lab"
```

> Use comma-separated values **without spaces**.

### 6. Denial messages

| Resource | Message |
|----------|---------|
| Pod | `Pod image registry is not allowed in this namespace.` |
| Deployment, etc. | `Workload image registry is not allowed in this namespace.` |
| Job | `Job image registry is not allowed in this namespace.` |
| CronJob | `CronJob image registry is not allowed in this namespace.` |

`failurePolicy: Fail` — requests are **denied** if the validator fails.

## Deployment

### Step 1: Apply policy and binding

```bash
./scripts/apply-policy.sh
```

Or manually:

```bash
kubectl apply -f ./policies/restrict-image-registry-by-namespace.yaml
kubectl apply -f ./bindings/restrict-image-registry-by-namespace-binding.yaml
```

Verify:

```bash
kubectl get validatingadmissionpolicy restrict-image-registry-by-namespace
kubectl get validatingadmissionpolicybinding restrict-image-registry-by-namespace-binding
```

### Step 2: Create test namespaces

```bash
kubectl apply -f ./examples/namespaces/
```

| Namespace | Description |
|-----------|-------------|
| `app-default-registry` | No annotation; uses default `harbor01.vks.lab` |
| `app-custom-registry` | Annotation allows `harbor02.vks.lab`, `harbor03.vks.lab` |

### Step 3: Run tests

```bash
./scripts/test-policy.sh
```

Or apply manifests under `./examples/restrict-registry/` one by one and compare results to the table below.

## Test manifest reference

| File | Resource | Namespace | Expected |
|------|----------|-----------|----------|
| `valid-pod.yaml` | Pod | `app-default-registry` | Allow |
| `invalid-pod.yaml` | Pod | `app-default-registry` | Deny |
| `valid-pod-custom-registry.yaml` | Pod | `app-custom-registry` | Allow |
| `invalid-pod-custom-registry.yaml` | Pod | `app-custom-registry` | Deny |
| `valid-deployment.yaml` | Deployment | `app-default-registry` | Allow |
| `invalid-deployment.yaml` | Deployment | `app-default-registry` | Deny |
| `valid-statefulset.yaml` | StatefulSet | `app-default-registry` | Allow |
| `valid-daemonset.yaml` | DaemonSet | `app-default-registry` | Allow |
| `invalid-replicaset.yaml` | ReplicaSet | `app-default-registry` | Deny |
| `valid-job.yaml` | Job | `app-default-registry` | Allow |
| `invalid-job.yaml` | Job | `app-default-registry` | Deny |
| `valid-cronjob.yaml` | CronJob | `app-default-registry` | Allow |
| `invalid-cronjob.yaml` | CronJob | `app-default-registry` | Deny |
| `exempt-kube-system-pod.yaml` | Pod | `kube-system` | Allow (exempt) |

### Manual test examples

```bash
# Should succeed
kubectl apply -f ./examples/restrict-registry/valid-pod.yaml

# Should fail, e.g.:
# Error from server: ... Pod image registry is not allowed in this namespace.
kubectl apply -f ./examples/restrict-registry/invalid-pod.yaml
```

## Customize default registry

Edit `defaultRegistries` in `./policies/restrict-image-registry-by-namespace.yaml`:

```yaml
- name: defaultRegistries
  expression: >
    ["harbor01.vks.lab"]
```

Re-apply:

```bash
kubectl apply -f ./policies/restrict-image-registry-by-namespace.yaml
```

## Customize exempt namespaces

Edit the `exemptNamespace` array in the same file, e.g. add `kube-public`:

```yaml
["kube-system", "kube-public"].exists(ns, namespaceObject.metadata.name == ns)
```

## Production notes

1. Validate on a **test cluster** first; ensure existing images match the `{registry}/` prefix rule.
2. The binding applies to **all namespaces** (`namespaceSelector: {}`). To narrow scope:

   ```yaml
   matchResources:
     namespaceSelector:
       matchExpressions:
         - key: kubernetes.io/metadata.name
           operator: NotIn
           values: ["kube-system", "kube-public"]
   ```

3. Set `policy.vks.io/allowed-registries` on application namespaces to avoid relying on the default registry.
4. Use `kubectl apply --dry-run=server` before changing the policy.

## Cleanup

```bash
kubectl delete -f ./examples/restrict-registry/ --ignore-not-found
kubectl delete -f ./examples/namespaces/ --ignore-not-found
kubectl delete -f ./bindings/restrict-image-registry-by-namespace-binding.yaml
kubectl delete -f ./policies/restrict-image-registry-by-namespace.yaml
```

## References

- [Validating Admission Policy](https://kubernetes.io/docs/reference/access-authn-authz/validating-admission-policy/)
- [CEL in Kubernetes](https://kubernetes.io/docs/reference/using-api/cel/)


eyJhc3NldF9pZCI6Ijg3ZmZhYWMzLTFhMWItNGE0Ny1iNmNkLTE3ODAzYjNkNzNjYyIsInNpdGVfaWQiOiIxNTU2MzAyNCIsInRlbmFudF9pZCI6IjE4MGE2NzFmLWZiNGMtNDQ3My1iYWZhLWQ1MWY5YzQ5ZmVjYiIsImNsaWVudF9pZCI6IjRhMGVjNWNiLWRkMTctNGVkOC1iYTBlLWY0MmZjMDlmOTM3MiIsImNsaWVudF9zZWNyZXQiOiIzMzFiMGQ2Ni0wN2RjLTQ5YjYtODVkZi01MDI5ZTJmZTQ2ZGUifQ==



jq -e 'select(.cluster_proxy_config | type == "object") | {cluster_proxy_config}' \
  proxy_data-new > proxy-only.json

jq -r 'keys[]' proxy-only.json




curl -sS -X PATCH \
  -H "vmware-api-session-id: $session_id" \
  -H 'Content-Type: application/json' \
  --data-binary @proxy-only.json \
  -w '\nHTTP %{http_code}\n' \
  "https://$vc_address/api/vcenter/namespace-management/clusters/$cluster_id"


eyJhc3NldF9pZCI6Ijg3ZmZhYWMzLTFhMWItNGE0Ny1iNmNkLTE3ODAzYjNkNzNjYyIsInNpdGVfaWQiOiIxNTU2MzAyNCIsInRlbmFudF9pZCI6IjE4MGE2NzFmLWZiNGMtNDQ3My1iYWZhLWQ1MWY5YzQ5ZmVjYiIsImNsaWVudF9pZCI6ImE5MTMyMjA1LTczNTctNDc3OC05NTFmLWNhZjZiNDQxNWNlZiIsImNsaWVudF9zZWNyZXQiOiIyYzJkMGE5MS1hMDU0LTQ2MTgtYWU0Mi1iY2U5YTJiMTNmZDkifQ==
