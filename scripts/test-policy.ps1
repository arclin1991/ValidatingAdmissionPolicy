# 依序套用測試 YAML，標示預期成功或拒絕
$ErrorActionPreference = "Continue"
$Root = Split-Path -Parent $PSScriptRoot

function Test-Apply {
    param(
        [string]$File,
        [string]$Expect
    )
    $path = Join-Path $Root $File
    Write-Host ""
    Write-Host "[$Expect] $File" -ForegroundColor $(if ($Expect -eq "PASS") { "Green" } else { "Yellow" })
    kubectl apply -f $path 2>&1
}

Write-Host "Creating test namespaces..." -ForegroundColor Cyan
kubectl apply -f (Join-Path $Root "examples\namespaces")

$tests = @(
    @{ File = "examples\restrict-registry\valid-pod.yaml"; Expect = "PASS" },
    @{ File = "examples\restrict-registry\invalid-pod.yaml"; Expect = "DENY" },
    @{ File = "examples\restrict-registry\valid-pod-custom-registry.yaml"; Expect = "PASS" },
    @{ File = "examples\restrict-registry\invalid-pod-custom-registry.yaml"; Expect = "DENY" },
    @{ File = "examples\restrict-registry\valid-deployment.yaml"; Expect = "PASS" },
    @{ File = "examples\restrict-registry\invalid-deployment.yaml"; Expect = "DENY" },
    @{ File = "examples\restrict-registry\valid-statefulset.yaml"; Expect = "PASS" },
    @{ File = "examples\restrict-registry\valid-daemonset.yaml"; Expect = "PASS" },
    @{ File = "examples\restrict-registry\invalid-replicaset.yaml"; Expect = "DENY" },
    @{ File = "examples\restrict-registry\valid-job.yaml"; Expect = "PASS" },
    @{ File = "examples\restrict-registry\invalid-job.yaml"; Expect = "DENY" },
    @{ File = "examples\restrict-registry\valid-cronjob.yaml"; Expect = "PASS" },
    @{ File = "examples\restrict-registry\invalid-cronjob.yaml"; Expect = "DENY" },
    @{ File = "examples\restrict-registry\exempt-kube-system-pod.yaml"; Expect = "PASS (exempt)" }
)

foreach ($t in $tests) {
    Test-Apply -File $t.File -Expect $t.Expect
}

Write-Host ""
Write-Host "Test run finished. Review output above." -ForegroundColor Cyan
