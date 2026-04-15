#!/bin/bash
# verify-admission.sh
# Проверка работы PodSecurity Admission

set -e

echo "============================================"
echo "Проверка PodSecurity Admission"
echo "============================================"

# Применяем namespace с политикой restricted
echo ""
echo "[1/4] Применение namespace audit-zone..."
kubectl apply -f 01-create-namespace.yaml

echo ""
echo "[2/4] Проверка labels namespace:"
kubectl get ns audit-zone -o yaml | grep -A5 "pod-security"

echo ""
echo "[3/4] Попытка создания небезопасных подов (должны быть отклонены):"

echo ""
echo "--- Привилегированный под ---"
kubectl apply -f insecure-manifests/01-privileged-pod.yaml 2>&1 || echo "✅ Отклонён (ожидаемо)"

echo ""
echo "--- Под с hostPath ---"
kubectl apply -f insecure-manifests/02-hostpath-pod.yaml 2>&1 || echo "✅ Отклонён (ожидаемо)"

echo ""
echo "--- Под от root (UID 0) ---"
kubectl apply -f insecure-manifests/03-root-user-pod.yaml 2>&1 || echo "✅ Отклонён (ожидаемо)"

echo ""
echo "[4/4] Попытка создания безопасных подов (должны быть созданы):"

echo ""
echo "--- Безопасный под (secure-pod) ---"
kubectl apply -f secure-manifests/01-secure.yaml

echo ""
echo "--- Безопасный под без hostPath ---"
kubectl apply -f secure-manifests/02-secure.yaml

echo ""
echo "--- Безопасный под с non-root ---"
kubectl apply -f secure-manifests/03-secure.yaml

echo ""
echo "=== Проверка созданных подов ==="
kubectl get pods -n audit-zone

echo ""
echo "============================================"
echo "Очистка (опционально): kubectl delete ns audit-zone"
echo "============================================"
read -p ""