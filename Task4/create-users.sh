#!/bin/bash
# create-all-users.sh
# Создание пользователей PropDevelopment

set -e

USER_DIR="./k8s-users-propdev"
mkdir -p ${USER_DIR}

echo "============================================"
echo "PropDevelopment - Creating users"
echo "============================================"

# CA сертификаты Minikube
CA_CERT="${HOME}/.minikube/ca.crt"
CA_KEY="${HOME}/.minikube/ca.key"

# Проверка CA
if [ ! -f "${CA_CERT}" ]; then
    echo "ERROR: CA certificate not found at ${CA_CERT}"
    echo "Make sure Minikube is running: minikube start"
    exit 1
fi

# Массив пользователей (username:group)
USERS=(
    "alekseev-dev:sales-developers"
    "kuznetsova-analyst:sales-analysts"
    "smirnov-dev:jku-developers"
    "vorobyeva-analyst:jku-analysts"
    "mikhailov-auditor:security-auditors"
    "petrov-sre:sre-team"
)

for USER_ENTRY in "${USERS[@]}"; do
    USERNAME="${USER_ENTRY%%:*}"
    GROUP="${USER_ENTRY##*:}"

    echo ""
    echo "Creating user: ${USERNAME} (group: ${GROUP})"

    # 1. Generate private key
    echo "  - Generating private key..."
    openssl genrsa -out "${USER_DIR}/${USERNAME}.key" 2048 2>/dev/null

    # 2. Generate CSR
    echo "  - Generating CSR..."
    openssl req -new -key "${USER_DIR}/${USERNAME}.key" \
        -out "${USER_DIR}/${USERNAME}.csr" \
        -subj "/CN=${USERNAME}/O=${GROUP}" 2>/dev/null

    # 3. Sign certificate with Minikube CA
    echo "  - Signing certificate..."
    openssl x509 -req -in "${USER_DIR}/${USERNAME}.csr" \
        -CA "${CA_CERT}" -CAkey "${CA_KEY}" -CAcreateserial \
        -out "${USER_DIR}/${USERNAME}.crt" -days 365 2>/dev/null

    # 4. Add user to kubeconfig
    echo "  - Adding to kubeconfig..."
    kubectl config set-credentials "${USERNAME}" \
        --client-certificate="${USER_DIR}/${USERNAME}.crt" \
        --client-key="${USER_DIR}/${USERNAME}.key" \
        --embed-certs=true > /dev/null

    # 5. Create context
    echo "  - Creating context..."
    kubectl config set-context "${USERNAME}-context" \
        --cluster=minikube \
        --user="${USERNAME}" > /dev/null

    echo "  ✅ ${USERNAME} created"
done

echo ""
echo "============================================"
echo "SUMMARY"
echo "============================================"

echo ""
echo "Users in kubeconfig:"
kubectl config get-users

echo ""
echo "Contexts:"
kubectl config get-contexts

echo ""
echo "Certificate files saved in: ${USER_DIR}"