# Examples for Kubernetes 1.32 and below

VAP admission tests using **`vks-harbor01.vks.lab/nginx/nginx:1.27`**.

Namespaces: `../namespaces/`

```bash
kubectl apply -f ./examples/namespaces/
./scripts/test-policy-1.32.sh
```
