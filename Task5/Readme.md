# Запуск Minikube
minikube start --cpus=4 --memory=8192

# Проверка
kubectl cluster-info
kubectl get nodes

### Создание
Для создания необходимо запустить скрипт create-services.sh
Результат будет примерно таким:
![create-services](create-services.png)

### Проверка
Для проверки можно запустить скрипт test-network-policies.sh
Результат будет примерно таким:
![test-network-policies](test-network-policies.png)