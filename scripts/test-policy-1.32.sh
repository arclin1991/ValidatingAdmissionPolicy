#!/usr/bin/env bash
# VAP tests for Kubernetes 1.32 and below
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

echo "=== Kubernetes 1.32 and below — VAP tests ==="
echo "Creating shared test namespaces..."
kubectl apply -f ./examples/namespaces/

BASE="examples/k8s-1.32/restrict-registry"

test_apply "$BASE/valid-pod.yaml" "PASS"
test_apply "$BASE/invalid-pod.yaml" "DENY"
test_apply "$BASE/valid-pod-custom-registry.yaml" "PASS"
test_apply "$BASE/invalid-pod-custom-registry.yaml" "DENY"
test_apply "$BASE/valid-deployment.yaml" "PASS"
test_apply "$BASE/invalid-deployment.yaml" "DENY"
test_apply "$BASE/valid-statefulset.yaml" "PASS"
test_apply "$BASE/valid-daemonset.yaml" "PASS"
test_apply "$BASE/invalid-replicaset.yaml" "DENY"
test_apply "$BASE/valid-job.yaml" "PASS"
test_apply "$BASE/invalid-job.yaml" "DENY"
test_apply "$BASE/valid-cronjob.yaml" "PASS"
test_apply "$BASE/invalid-cronjob.yaml" "DENY"
test_apply "$BASE/exempt-kube-system-pod.yaml" "PASS (exempt)"

echo ""
echo "1.32 test run finished."
