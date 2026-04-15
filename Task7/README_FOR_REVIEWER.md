# Task 7: Аудит и обеспечение соответствия политике безопасности контейнеров

### Предварительная установка Gatekeeper
```bash
kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.14/deploy/gatekeeper.yaml
```

### Проверка
kubectl get pods -n gatekeeper-system

### Создаём namespace
kubectl apply -f 01-create-namespace.yaml

### Применяем Gatekeeper конфигурации
kubectl apply -f gatekeeper/constraint-templates/privileged.yaml
kubectl apply -f gatekeeper/constraint-templates/hostpath.yaml
kubectl apply -f gatekeeper/constraint-templates/runasnonroot.yaml

kubectl apply -f gatekeeper/constraints/privileged.yaml
kubectl apply -f gatekeeper/constraints/hostpath.yaml
kubectl apply -f gatekeeper/constraints/runasnonroot.yaml

### Просмотр всех Constraints
kubectl get constraints

### Проверка небезопасных подов (должны быть отклонены Gatekeeper)
kubectl apply -f insecure-manifests/01-privileged-pod.yaml
kubectl apply -f insecure-manifests/02-hostpath-pod.yaml
kubectl apply -f insecure-manifests/03-root-user-pod.yaml

### Создаём безопасные поды
kubectl apply -f secure-manifests\01-secure.yaml
kubectl apply -f secure-manifests\02-secure.yaml
kubectl apply -f secure-manifests\03-secure.yaml


## Выполненные действия

### 1. PodSecurity Admission
- Создан namespace `audit-zone` с метками:
    - `pod-security.kubernetes.io/enforce: restricted`
    - `pod-security.kubernetes.io/audit: restricted`
    - `pod-security.kubernetes.io/warn: restricted`

### 2. Небезопасные манифесты (insecure-manifests/)
| Файл                       | Нарушение               |
|----------------------------|-------------------------|
| `01-privileged-pod.yaml`   | `privileged: true`      |
| `02-hostpath-pod.yaml`     | монтирование `hostPath` |
| `03-root-user-pod.yaml`    | `runAsUser: 0` (root)   |

### 3. Безопасные манифесты (secure-manifests/)
- Убраны все нарушения
- Добавлены:
    - `readOnlyRootFilesystem: true`
    - `runAsNonRoot: true`
    - `allowPrivilegeEscalation: false`
    - `capabilities.drop: ["ALL"]`
    - `hostPath` заменён на `emptyDir`

### 4. OPA Gatekeeper
Установлены 3 ConstraintTemplate и соответствующие Constraints:

| Шаблон              | Назначение                                     | Constraint              |
|---------------------|------------------------------------------------|-------------------------|
| `privileged.yaml`   | Запрет `privileged: true`                      | `prohibit-privileged`   |
| `hostpath.yaml`     | Запрет `hostPath`                              | `prohibit-hostpath`     |
| `runasnonroot.yaml` | Требование `runAsNonRoot: true` и запрет UID 0 | `require-runasnonroot`  |

### 5. Проверочные скрипты
| Скрипт                  | Назначение                       |
|-------------------------|----------------------------------|
| `verify-admission.sh`   | Проверка PodSecurity Admission   |
| `validate-security.sh`  | Полная проверка Gatekeeper       |
