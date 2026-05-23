#!/usr/bin/env bash
# VAP tests + runnable workloads for Kubernetes 1.35+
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

echo "=== Kubernetes 1.35+ — VAP tests ==="
echo "Creating test namespaces (app-default-registry, app-custom-registry, ivt)..."
kubectl apply -f ./examples/k8s-1.35/namespaces/

BASE="examples/k8s-1.35/restrict-registry"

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
echo "=== Kubernetes 1.35+ — Runnable workload (ivt) ==="
test_apply "$BASE/valid-deployment-ivt.yaml" "PASS + check Running"
test_apply "$BASE/valid-daemonset-ivt.yaml" "PASS + check DaemonSet pods"
test_apply "$BASE/invalid-pod-ivt.yaml" "DENY"

echo ""
echo "1.35 test run finished."
echo "Check Running: kubectl -n ivt rollout status deployment/nginx-allow"
