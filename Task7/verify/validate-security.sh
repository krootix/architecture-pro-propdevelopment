#!/bin/bash
# validate-security.sh
# Проверка работы OPA Gatekeeper

set -e

echo "============================================"
echo "Проверка OPA Gatekeeper"
echo "============================================"

# Проверка установки Gatekeeper
echo ""
echo "[1/7] Проверка установки Gatekeeper..."
if kubectl get ns gatekeeper-system 2>/dev/null; then
    echo "✅ Gatekeeper установлен"
else
    echo "❌ Gatekeeper не установлен"
    echo "Установка: kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.14/deploy/gatekeeper.yaml"
    exit 1
fi

echo ""
echo "[2/7] Применение namespace audit-zone..."
kubectl apply -f 01-create-namespace.yaml

echo ""
echo "[3/7] Применение ConstraintTemplates..."
kubectl apply -f gatekeeper/constraint-templates/privileged.yaml
kubectl apply -f gatekeeper/constraint-templates/hostpath.yaml
kubectl apply -f gatekeeper/constraint-templates/runasnonroot.yaml

echo ""
echo "[4/7] Ожидание готовности шаблонов..."
sleep 5

echo ""
echo "[5/7] Применение Constraints..."
kubectl apply -f gatekeeper/constraints/privileged.yaml
kubectl apply -f gatekeeper/constraints/hostpath.yaml
kubectl apply -f gatekeeper/constraints/runasnonroot.yaml

echo ""
echo "[6/7] Проверка Constraints:"
kubectl get constraints

echo ""
echo "[7/7] Проверка Gatekeeper (попытка создания небезопасных подов):"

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
echo "=== Создание безопасных подов ==="
kubectl apply -f secure-manifests/01-secure.yaml
kubectl apply -f secure-manifests/02-secure.yaml
kubectl apply -f secure-manifests/03-secure.yaml

echo ""
echo "=== Поды в namespace audit-zone ==="
kubectl get pods -n audit-zone

echo ""
echo "============================================"
echo "Проверка завершена"
echo "============================================"

read -p ""