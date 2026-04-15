#!/bin/bash
# simulate-incident-fixed.sh
# Исправленная симуляция инцидентов

set -e

echo "=== Simulating security incidents ==="

# 1. Создаём namespace
kubectl create ns secure-ops 2>/dev/null || echo "Namespace already exists"
kubectl config set-context --current --namespace=secure-ops

# 2. Создаём ServiceAccount
kubectl create sa monitoring 2>/dev/null || echo "SA already exists"

# 3. Запускаем под attacker
kubectl delete pod attacker-pod --force --grace-period=0 2>/dev/null || true
kubectl run attacker-pod --image=alpine --command -- sleep 3600

# 4. Проверяем права на secrets
echo "=== Check permissions (should be 'no') ==="
kubectl auth can-i get secrets --as=system:serviceaccount:secure-ops:monitoring

# 5. Пытаемся прочитать секрет (должно быть отказано)
echo "=== Attempt to read secret (should fail) ==="
SECRET_NAME=$(kubectl get secrets -n kube-system 2>/dev/null | grep -E "default-token|kubernetes.io/service-account-token" | head -n1 | awk '{print $1}')
if [ -n "$SECRET_NAME" ]; then
    kubectl get secret -n kube-system $SECRET_NAME --as=system:serviceaccount:secure-ops:monitoring 2>&1 || echo "Access denied (expected)"
fi

# 6. Создаём привилегированный под
echo "=== Creating privileged pod ==="
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: privileged-pod
spec:
  containers:
  - name: pwn
    image: alpine
    command: ["sleep", "3600"]
    securityContext:
      privileged: true
  restartPolicy: Never
EOF

# 7. Выполняем команду в чужом поде (coredns)
echo "=== Exec into coredns pod ==="
COREDNS_POD=$(kubectl get pods -n kube-system 2>/dev/null | grep coredns | head -n1 | awk '{print $1}')
if [ -n "$COREDNS_POD" ]; then
    kubectl exec -n kube-system $COREDNS_POD -- ls /etc/ 2>&1 || echo "Exec failed (may be normal)"
fi

# 8. Создаём RoleBinding для эскалации привилегий
echo "=== Creating RoleBinding for privilege escalation ==="
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: escalate-binding
subjects:
- kind: ServiceAccount
  name: monitoring
  namespace: secure-ops
roleRef:
  kind: ClusterRole
  name: cluster-admin
  apiGroup: rbac.authorization.k8s.io
EOF

# 9. Проверяем права после эскалации
echo "=== Check permissions after escalation (should be 'yes') ==="
kubectl auth can-i get secrets --as=system:serviceaccount:secure-ops:monitoring

echo ""
echo "=== Simulation complete ==="
echo "Check audit log: docker exec kind-control-plane cat /var/log/kubernetes/audit.log"

read -p ""