#!/usr/bin/env bash
# Apply ValidatingAdmissionPolicy and Binding from repository root
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "Applying policy..."
kubectl apply -f ./policies/restrict-image-registry-by-namespace.yaml

echo "Applying binding..."
kubectl apply -f ./bindings/restrict-image-registry-by-namespace-binding.yaml

echo "Done."
kubectl get validatingadmissionpolicy restrict-image-registry-by-namespace
kubectl get validatingadmissionpolicybinding restrict-image-registry-by-namespace-binding
