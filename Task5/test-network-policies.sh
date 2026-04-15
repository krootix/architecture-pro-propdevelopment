#!/bin/bash
# test-network-policies.sh

echo "============================================"
echo "Проверка сетевых политик"
echo "============================================"

# Функция проверки подключения
test_connection() {
    local FROM_POD=$1
    local TARGET_SVC=$2
    local SHOULD_WORK=$3
    local DESCRIPTION=$4

    RESULT=$(kubectl exec $FROM_POD -- wget -qO- --timeout=2 http://$TARGET_SVC 2>&1)

    if [ "$SHOULD_WORK" = "true" ]; then
        if echo "$RESULT" | grep -q "nginx"; then
            echo "✅ $DESCRIPTION: ДОСТУПЕН"
        else
            echo "❌ $DESCRIPTION: НЕ ДОСТУПЕН (должен быть доступен)"
        fi
    else
        if echo "$RESULT" | grep -q "nginx"; then
            echo "❌ $DESCRIPTION: ДОСТУПЕН (должен быть заблокирован)"
        else
            echo "✅ $DESCRIPTION: ЗАБЛОКИРОВАН"
        fi
    fi
}

# Создаём тестовые поды в фоне
kubectl run test-front --image=alpine -- sleep 3600 &
kubectl run test-admin-front --image=alpine -- sleep 3600 &
kubectl run test-backend --image=alpine -- sleep 3600 &
kubectl run test-admin-backend --image=alpine -- sleep 3600 &
sleep 10

echo ""
echo "=== Проверка разрешённых подключений ==="
test_connection "test-front" "back-end-api-app" true "front-end → back-end-api"
test_connection "test-backend" "front-end-app" true "back-end-api → front-end"
test_connection "test-admin-front" "admin-back-end-api-app" true "admin-front-end → admin-back-end-api"
test_connection "test-admin-backend" "admin-front-end-app" true "admin-back-end-api → admin-front-end"

echo ""
echo "=== Проверка запрещённых подключений ==="
test_connection "test-front" "admin-back-end-api-app" false "front-end → admin-back-end-api"
test_connection "test-front" "admin-front-end-app" false "front-end → admin-front-end"
test_connection "test-admin-front" "back-end-api-app" false "admin-front-end → back-end-api"
test_connection "test-admin-front" "front-end-app" false "admin-front-end → front-end"
test_connection "test-admin-backend" "back-end-api-app" false "admin-back-end-api → back-end-api"

# Очистка
#kubectl delete pod test-front test-admin-front test-backend test-admin-backend --force --grace-period=0 2>/dev/null

echo ""
echo "============================================"
echo "Проверка завершена"
echo "============================================"
read -p ""