# Namespaces for Kubernetes 1.35+ tests

Apply all namespaces before running `restrict-registry` manifests:

```bash
kubectl apply -f ./examples/k8s-1.35/namespaces/
```

| Namespace | Registry (VAP) | Used by |
|-----------|----------------|---------|
| `app-default-registry` | Default `vks-harbor01.vks.lab` | Most VAP pass/deny tests |
| `app-custom-registry` | Annotation `vks-harbor01.vks.lab` | `*-pod-custom-registry.yaml` |
| `ivt` | Annotation `vks-harbor01.vks.lab` | `*-ivt.yaml`, DaemonSet/Deployment in `ivt` |
| `kube-system` | Exempt (cluster built-in) | `exempt-kube-system-pod.yaml` |

All valid workloads use image: `vks-harbor01.vks.lab/nginx/nginx:1.27`
