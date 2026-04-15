#!/bin/bash
# bind-roles.sh
# Связывание пользователей с ролями в доменах PropDevelopment

set -e

echo "============================================"
echo "PropDevelopment - Binding users to roles"
echo "============================================"

# ------------------------------------------------------------
# 1. Домен ПРОДАЖИ (sales)
# ------------------------------------------------------------
echo ""
echo "=== Sales domain ==="

for NS in sales-dev sales-staging; do
    # Разработчик → sales-edit
    kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: sales-developers-binding
  namespace: ${NS}
subjects:
- kind: User
  name: alekseev-dev
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: sales-edit
  apiGroup: rbac.authorization.k8s.io
EOF

    # Аналитик → sales-view
    kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: sales-analysts-binding
  namespace: ${NS}
subjects:
- kind: User
  name: kuznetsova-analyst
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: sales-view
  apiGroup: rbac.authorization.k8s.io
EOF

    echo "  ✅ ${NS} - bindings created"
done

# ------------------------------------------------------------
# 2. Домен ЖКУ (jku)
# ------------------------------------------------------------
echo ""
echo "=== JKU domain ==="

for NS in jku-dev jku-staging; do
    # Разработчик → jku-edit
    kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: jku-developers-binding
  namespace: ${NS}
subjects:
- kind: User
  name: smirnov-dev
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: jku-edit
  apiGroup: rbac.authorization.k8s.io
EOF

    # Аналитик → jku-view
    kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: jku-analysts-binding
  namespace: ${NS}
subjects:
- kind: User
  name: vorobyeva-analyst
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: jku-view
  apiGroup: rbac.authorization.k8s.io
EOF

    echo "  ✅ ${NS} - bindings created"
done

# ------------------------------------------------------------
# 3. Домен ФИНАНСЫ (finance)
# ------------------------------------------------------------
echo ""
echo "=== Finance domain ==="

for NS in finance-dev finance-staging; do
    kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: finance-developers-binding
  namespace: ${NS}
subjects:
- kind: User
  name: petrov-sre
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: finance-edit
  apiGroup: rbac.authorization.k8s.io
EOF

    echo "  ✅ ${NS} - bindings created"
done

# ------------------------------------------------------------
# 4. Домен ДАННЫЕ (data)
# ------------------------------------------------------------
echo ""
echo "=== Data domain ==="

for NS in data-dev data-staging; do
    kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: data-engineers-binding
  namespace: ${NS}
subjects:
- kind: User
  name: petrov-sre
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: data-edit
  apiGroup: rbac.authorization.k8s.io
EOF

    echo "  ✅ ${NS} - bindings created"
done

# ------------------------------------------------------------
# 5. АУДИТОР (во всех namespace)
# ------------------------------------------------------------
echo ""
echo "=== Auditor (all namespaces) ==="

ALL_NAMESPACES=$(kubectl get namespaces -o jsonpath='{.items[*].metadata.name}' | grep -E "sales|jku|finance|data")

for NS in ${ALL_NAMESPACES}; do
    kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: security-auditors-binding
  namespace: ${NS}
subjects:
- kind: User
  name: mikhailov-auditor
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: domain-audit
  apiGroup: rbac.authorization.k8s.io
EOF
    echo "  ✅ ${NS} - auditor binding created"
done

# ------------------------------------------------------------
# 6. SRE (ClusterRoleBinding для всего кластера)
# ------------------------------------------------------------
echo ""
echo "=== SRE (cluster-admin) ==="

kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: sre-team-binding
subjects:
- kind: User
  name: petrov-sre
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: cluster-admin
  apiGroup: rbac.authorization.k8s.io
EOF
echo "  ✅ cluster-admin binding created for petrov-sre"

echo ""
echo "============================================"
echo "✅ All bindings created successfully"
echo "============================================"