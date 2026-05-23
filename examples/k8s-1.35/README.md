# Examples for Kubernetes 1.35 and above

Test image: **`vks-harbor01.vks.lab/nginx/nginx:1.27`**

## Layout

```
k8s-1.35/
├── namespaces/           # All test namespaces (apply first)
│   ├── app-default-registry.yaml
│   ├── app-custom-registry.yaml
│   └── ivt.yaml
└── restrict-registry/    # Workloads (namespace must match namespaces/)
```

| Namespace | Registry (VAP) | Manifests |
|-----------|----------------|-----------|
| `app-default-registry` | Default `vks-harbor01.vks.lab` | `valid-pod.yaml`, `valid-deployment.yaml`, `valid-daemonset.yaml`, … |
| `app-custom-registry` | Annotation `vks-harbor01.vks.lab` | `*-pod-custom-registry.yaml` |
| `ivt` | Annotation `vks-harbor01.vks.lab` | `*-ivt.yaml`, runnable nginx workloads |
| `kube-system` | Exempt (built-in) | `exempt-kube-system-pod.yaml` |

Valid workloads include `securityContext` for **Pod Security `restricted:latest`**.

## Run tests

```bash
kubectl apply -f ./examples/k8s-1.35/namespaces/
./scripts/test-policy-1.35.sh
```

Check workloads in `ivt`:

```bash
kubectl -n ivt rollout status deployment/nginx-allow
kubectl -n ivt get daemonset,pods -o wide
```
