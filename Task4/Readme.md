# Для создания пользователей используется скрипт create-users.ps1 (приложен также .sh скрипт, но он может не работать)

# Запуск Minikube
minikube start --cpus=4 --memory=8192

# Проверка
kubectl cluster-info
kubectl get nodes