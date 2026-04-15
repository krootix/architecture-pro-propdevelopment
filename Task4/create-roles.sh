#!/bin/bash
# apply-all-roles.sh - применение всех ролей из YAML-файла

set -e

echo "============================================"
echo "PropDevelopment - создание всех ролей"
echo "============================================"

# 1. Создание namespace
echo ""
echo "=== Создание namespace ==="
for NS in sales-dev sales-staging sales-prod \
          jku-dev jku-staging jku-prod \
          finance-dev finance-staging finance-prod \
          data-dev data-staging data-prod; do
  kubectl create namespace ${NS} --dry-run=client -o yaml | kubectl apply -f - 2>/dev/null || true
  echo "  ✅ ${NS}"
done

# 2. Применение всех ролей из YAML-файла
echo ""
echo "=== Создание ролей ==="
kubectl apply -f all-roles.yaml

# 3. Проверка
echo ""
echo "=== Проверка созданных ролей ==="
echo ""
echo "sales-dev:"
kubectl get roles -n sales-dev
echo ""
echo "jku-dev:"
kubectl get roles -n jku-dev
echo ""
echo "finance-dev:"
kubectl get roles -n finance-dev
echo ""
echo "data-dev:"
kubectl get roles -n data-dev
echo ""
echo "ClusterRole:"
kubectl get clusterrole cluster-admin

echo ""
echo "✅ Все роли созданы"
read -p ""