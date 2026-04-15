# verify/validate-security.ps1
# Запускать из папки verify: cd Task7/verify && .\validate-security.ps1

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "OPA Gatekeeper Validation" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

Write-Host "`n[1/7] Checking Gatekeeper installation..." -ForegroundColor Yellow
$gk = kubectl get ns gatekeeper-system 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] Gatekeeper installed" -ForegroundColor Green
} else {
    Write-Host "[ERROR] Gatekeeper not installed" -ForegroundColor Red
    Write-Host "Install: kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.14/deploy/gatekeeper.yaml" -ForegroundColor Yellow
    exit 1
}

Write-Host "`n[2/7] Applying namespace audit-zone..." -ForegroundColor Yellow
kubectl apply -f 01-create-namespace.yaml

Write-Host "`n[3/7] Applying ConstraintTemplates..." -ForegroundColor Yellow
kubectl apply -f gatekeeper\constraint-templates\privileged.yaml
kubectl apply -f gatekeeper\constraint-templates\hostpath.yaml
kubectl apply -f gatekeeper\constraint-templates\runasnonroot.yaml

Write-Host "`n[4/7] Waiting for templates..." -ForegroundColor Yellow
Start-Sleep -Seconds 5

Write-Host "`n[5/7] Applying Constraints..." -ForegroundColor Yellow
kubectl apply -f gatekeeper\constraints\privileged.yaml
kubectl apply -f gatekeeper\constraints\hostpath.yaml
kubectl apply -f gatekeeper\constraints\runasnonroot.yaml

Write-Host "`n[6/7] Checking Constraints:" -ForegroundColor Yellow
kubectl get constraints

Write-Host "`n[7/7] Testing insecure pods (should be rejected):" -ForegroundColor Yellow

Write-Host "`n--- Privileged pod ---" -ForegroundColor Cyan
kubectl apply -f insecure-manifests\01-privileged-pod.yaml 2>&1
if ($LASTEXITCODE -ne 0) { Write-Host "[OK] Rejected (expected)" -ForegroundColor Green }

Write-Host "`n--- HostPath pod ---" -ForegroundColor Cyan
kubectl apply -f insecure-manifests\02-hostpath-pod.yaml 2>&1
if ($LASTEXITCODE -ne 0) { Write-Host "[OK] Rejected (expected)" -ForegroundColor Green }

Write-Host "`n--- Root user pod ---" -ForegroundColor Cyan
kubectl apply -f insecure-manifests\03-root-user-pod.yaml 2>&1
if ($LASTEXITCODE -ne 0) { Write-Host "[OK] Rejected (expected)" -ForegroundColor Green }

Write-Host "`n=== Creating secure pods ===" -ForegroundColor Yellow
kubectl apply -f secure-manifests\01-secure.yaml
kubectl apply -f secure-manifests\02-secure.yaml
kubectl apply -f secure-manifests\03-secure.yaml

Write-Host "`n=== Pods in audit-zone namespace ===" -ForegroundColor Yellow
kubectl get pods -n audit-zone

Write-Host "`n============================================" -ForegroundColor Green
Write-Host "Validation completed" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green