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
│   ├── namespaces/              # Shared test namespaces
│   ├── restrict-registry/       # Legacy path (same as k8s-1.32)
│   ├── k8s-1.32/restrict-registry/   # VAP tests for Kubernetes ≤ 1.32
│   └── k8s-1.35/                   # VAP tests + runnable workloads for ≥ 1.35
│       ├── namespaces/             # app-default-registry, app-custom-registry, ivt
│       └── restrict-registry/
└── scripts/
    ├── apply-policy.sh
    ├── test-policy.sh         # Auto-detect or pass 1.32 / 1.35
    ├── test-policy-1.32.sh
    └── test-policy-1.35.sh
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
| `vks-harbor01.vks.lab/nginx/nginx:1.27` | Allow |
| `vks-harbor01.vks.lab/nginx/nginx` | Allow |
| `docker.io/library/nginx:latest` | Deny |
| `nginx:latest` | Deny (no registry prefix) |

### 3. Allowed registries (priority)

```
Namespace exempt?
  └─ yes → skip check
  └─ no  → Namespace has annotation policy.vks.io/allowed-registries?
            └─ yes → use annotation value (comma-separated)
            └─ no  → use default ["vks-harbor01.vks.lab"]
```

### 4. Exempt namespaces

These namespaces are **not** checked (`exemptNamespace`):

- `kube-system`

### 5. Per-namespace custom registries

Override the allow list on the Namespace:

```yaml
metadata:
  annotations:
    policy.vks.io/allowed-registries: "vks-harbor01.vks.lab"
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

**Kubernetes 1.32 and below:**

```bash
kubectl apply -f ./examples/namespaces/
```

**Kubernetes 1.35 and above** (namespaces match `k8s-1.35/restrict-registry/` manifests):

```bash
kubectl apply -f ./examples/k8s-1.35/namespaces/
```

| Namespace | 1.32 path | 1.35 path | Registry |
|-----------|-----------|-----------|----------|
| `app-default-registry` | `examples/namespaces/` | `examples/k8s-1.35/namespaces/` | Default `vks-harbor01.vks.lab` |
| `app-custom-registry` | `examples/namespaces/` | `examples/k8s-1.35/namespaces/` | Annotation `vks-harbor01.vks.lab` |
| `ivt` | — | `examples/k8s-1.35/namespaces/` | Annotation `vks-harbor01.vks.lab` |

### Step 3: Run tests (pick your cluster version)

| Cluster | Command |
|---------|---------|
| Kubernetes **1.32 and below** | `./scripts/test-policy-1.32.sh` |
| Kubernetes **1.35 and above** | `./scripts/test-policy-1.35.sh` |
| Auto-detect minor version | `./scripts/test-policy.sh` |

See also: [examples/k8s-1.32/README.md](./examples/k8s-1.32/README.md), [examples/k8s-1.35/README.md](./examples/k8s-1.35/README.md).

## Test manifest reference (k8s-1.32 and k8s-1.35)

Paths: `./examples/k8s-1.32/restrict-registry/` or `./examples/k8s-1.35/restrict-registry/`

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

### Extra tests for Kubernetes 1.35+ only

| File | Description |
|------|-------------|
| `valid-deployment-ivt.yaml` | Runnable hardened nginx in `ivt` (`vks-harbor01` via annotation) |
| `valid-deployment-ivt-port80.yaml` | Alternative if image listens on port 80 |
| `valid-daemonset-ivt.yaml` | DaemonSet in `ivt` with restricted Pod Security |
| `invalid-pod-ivt.yaml` | Deny wrong registry in `ivt` |

### Manual test examples

```bash
# 1.32 cluster
kubectl apply -f ./examples/k8s-1.32/restrict-registry/valid-pod.yaml

# 1.35 cluster — namespaces then workloads
kubectl apply -f ./examples/k8s-1.35/namespaces/
kubectl apply -f ./examples/k8s-1.35/restrict-registry/valid-deployment-ivt.yaml
kubectl apply -f ./examples/k8s-1.35/restrict-registry/valid-daemonset-ivt.yaml
```

## Troubleshooting: VAP passes but Pod is not Running (1.35)

If `kubectl apply` succeeds but the Pod stays `CrashLoopBackOff`, the issue is **workload configuration**, not the admission policy.

```bash
kubectl -n ivt describe pod -l app=nginx-allow
kubectl -n ivt logs -l app=nginx-allow --previous
```

| Symptom | Fix |
|---------|-----|
| Cannot bind port 80 / permission denied | Use `valid-deployment-ivt-port80.yaml` |
| Read-only file system on `/var/log/nginx` | Use `valid-deployment-ivt.yaml` (includes `nginx-log` emptyDir) |

## Customize default registry

Edit `defaultRegistries` in `./policies/restrict-image-registry-by-namespace.yaml`:

```yaml
- name: defaultRegistries
  expression: >
    ["vks-harbor01.vks.lab"]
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
kubectl delete -f ./examples/k8s-1.32/restrict-registry/ --ignore-not-found
kubectl delete -f ./examples/k8s-1.35/restrict-registry/ --ignore-not-found
kubectl delete -f ./examples/k8s-1.35/namespaces/ --ignore-not-found
kubectl delete -f ./examples/restrict-registry/ --ignore-not-found
kubectl delete -f ./examples/namespaces/ --ignore-not-found
kubectl delete -f ./bindings/restrict-image-registry-by-namespace-binding.yaml
kubectl delete -f ./policies/restrict-image-registry-by-namespace.yaml
```

## References

- [Validating Admission Policy](https://kubernetes.io/docs/reference/access-authn-authz/validating-admission-policy/)
- [CEL in Kubernetes](https://kubernetes.io/docs/reference/using-api/cel/)
