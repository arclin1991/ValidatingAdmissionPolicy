# 套用 ValidatingAdmissionPolicy 與 Binding
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot

Write-Host "Applying policy..." -ForegroundColor Cyan
kubectl apply -f (Join-Path $Root "policies\restrict-image-registry-by-namespace.yaml")

Write-Host "Applying binding..." -ForegroundColor Cyan
kubectl apply -f (Join-Path $Root "bindings\restrict-image-registry-by-namespace-binding.yaml")

Write-Host "Done." -ForegroundColor Green
kubectl get validatingadmissionpolicy restrict-image-registry-by-namespace
kubectl get validatingadmissionpolicybinding restrict-image-registry-by-namespace-binding
