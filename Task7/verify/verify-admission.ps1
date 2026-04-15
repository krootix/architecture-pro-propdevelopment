# verify/verify-admission.ps1
# Запускать из папки verify: cd Task7/verify && .\verify-admission.ps1

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "PodSecurity Admission Validation" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

Write-Host "`n[1/4] Applying namespace audit-zone..." -ForegroundColor Yellow
kubectl apply -f 01-create-namespace.yaml

Write-Host "`n[2/4] Checking namespace labels:" -ForegroundColor Yellow
kubectl get ns audit-zone -o yaml | Select-String "pod-security"

Write-Host "`n[3/4] Testing insecure pods (should be rejected):" -ForegroundColor Yellow

Write-Host "`n--- Privileged pod ---" -ForegroundColor Cyan
kubectl apply -f insecure-manifests\01-privileged-pod.yaml 2>&1
if ($LASTEXITCODE -ne 0) { Write-Host "[OK] Rejected (expected)" -ForegroundColor Green }

Write-Host "`n--- HostPath pod ---" -ForegroundColor Cyan
kubectl apply -f insecure-manifests\02-hostpath-pod.yaml 2>&1
if ($LASTEXITCODE -ne 0) { Write-Host "[OK] Rejected (expected)" -ForegroundColor Green }

Write-Host "`n--- Root user pod ---" -ForegroundColor Cyan
kubectl apply -f insecure-manifests\03-root-user-pod.yaml 2>&1
if ($LASTEXITCODE -ne 0) { Write-Host "[OK] Rejected (expected)" -ForegroundColor Green }

Write-Host "`n[4/4] Creating secure pods (should be created):" -ForegroundColor Yellow

Write-Host "`n--- Secure pod ---" -ForegroundColor Cyan
kubectl apply -f secure-manifests\01-secure.yaml

Write-Host "`n--- Secure pod without hostPath ---" -ForegroundColor Cyan
kubectl apply -f secure-manifests\02-secure.yaml

Write-Host "`n--- Secure pod non-root ---" -ForegroundColor Cyan
kubectl apply -f secure-manifests\03-secure.yaml

Write-Host "`n=== Pods in audit-zone namespace ===" -ForegroundColor Yellow
kubectl get pods -n audit-zone

Write-Host "`n============================================" -ForegroundColor Green
Write-Host "Validation completed" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green