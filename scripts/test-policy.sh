#!/usr/bin/env bash
# Apply test manifests in order; labels show expected PASS or DENY
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

test_apply() {
  local file="$1"
  local expect="$2"
  echo ""
  echo "[$expect] $file"
  kubectl apply -f "./$file" 2>&1 || true
}

echo "Creating test namespaces..."
kubectl apply -f ./examples/namespaces/

test_apply "examples/restrict-registry/valid-pod.yaml" "PASS"
test_apply "examples/restrict-registry/invalid-pod.yaml" "DENY"
test_apply "examples/restrict-registry/valid-pod-custom-registry.yaml" "PASS"
test_apply "examples/restrict-registry/invalid-pod-custom-registry.yaml" "DENY"
test_apply "examples/restrict-registry/valid-deployment.yaml" "PASS"
test_apply "examples/restrict-registry/invalid-deployment.yaml" "DENY"
test_apply "examples/restrict-registry/valid-statefulset.yaml" "PASS"
test_apply "examples/restrict-registry/valid-daemonset.yaml" "PASS"
test_apply "examples/restrict-registry/invalid-replicaset.yaml" "DENY"
test_apply "examples/restrict-registry/valid-job.yaml" "PASS"
test_apply "examples/restrict-registry/invalid-job.yaml" "DENY"
test_apply "examples/restrict-registry/valid-cronjob.yaml" "PASS"
test_apply "examples/restrict-registry/invalid-cronjob.yaml" "DENY"
test_apply "examples/restrict-registry/exempt-kube-system-pod.yaml" "PASS (exempt)"

echo ""
echo "Test run finished. Review output above."
