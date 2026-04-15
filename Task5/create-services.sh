#!/bin/bash
# create-services.sh - создание 4 сервисов с метками

echo "============================================"
echo "Создание сервисов с метками"
echo "============================================"

# 1. front-end
kubectl run front-end-app --image=nginx --labels role=front-end --expose --port 80
echo "✅ front-end-app создан"

# 2. back-end-api
kubectl run back-end-api-app --image=nginx --labels role=back-end-api --expose --port 80
echo "✅ back-end-api-app создан"

# 3. admin-front-end
kubectl run admin-front-end-app --image=nginx --labels role=admin-front-end --expose --port 80
echo "✅ admin-front-end-app создан"

# 4. admin-back-end-api
kubectl run admin-back-end-api-app --image=nginx --labels role=admin-back-end-api --expose --port 80
echo "✅ admin-back-end-api-app создан"

echo ""
echo "Все сервисы созданы:"
kubectl get pods -o wide
echo ""
kubectl get svc
read -p ""