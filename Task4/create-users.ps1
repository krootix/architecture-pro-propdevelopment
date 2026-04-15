# create-all-users.ps1
# Создание пользователей PropDevelopment

$ErrorActionPreference = "Continue"

$USER_DIR = ".\k8s-users-propdev"
New-Item -ItemType Directory -Force -Path $USER_DIR | Out-Null

Write-Host "============================================"
Write-Host "PropDevelopment - Creating users"
Write-Host "============================================"

# Массив пользователей
$USERS = @(
    @{Name = "alekseev-dev"; Group = "sales-developers"}
    @{Name = "kuznetsova-analyst"; Group = "sales-analysts"}
    @{Name = "smirnov-dev"; Group = "jku-developers"}
    @{Name = "vorobyeva-analyst"; Group = "jku-analysts"}
    @{Name = "mikhailov-auditor"; Group = "security-auditors"}
    @{Name = "petrov-sre"; Group = "sre-team"}
)

# Пути к CA сертификатам Minikube
$CA_CERT = "$env:USERPROFILE\.minikube\ca.crt"
$CA_KEY = "$env:USERPROFILE\.minikube\ca.key"

# Проверка существования CA
if (-not (Test-Path $CA_CERT)) {
    Write-Host "ERROR: CA certificate not found at $CA_CERT" -ForegroundColor Red
    Write-Host "Make sure Minikube is running: minikube start" -ForegroundColor Yellow
    exit 1
}

foreach ($USER in $USERS) {
    $USERNAME = $USER.Name
    $GROUP = $USER.Group

    Write-Host "`nCreating user: $USERNAME (group: $GROUP)" -ForegroundColor Cyan

    # 1. Generate private key
    Write-Host "  - Generating private key..."
    & openssl genrsa -out "$USER_DIR\$USERNAME.key" 2048

    if ($LASTEXITCODE -ne 0) {
        Write-Host "    ERROR: Failed to generate key" -ForegroundColor Red
        continue
    }

    # 2. Generate CSR
    Write-Host "  - Generating CSR..."
    & openssl req -new -key "$USER_DIR\$USERNAME.key" `
        -out "$USER_DIR\$USERNAME.csr" `
        -subj "/CN=$USERNAME/O=$GROUP"

    if ($LASTEXITCODE -ne 0) {
        Write-Host "    ERROR: Failed to generate CSR" -ForegroundColor Red
        continue
    }

    # 3. Sign certificate with Minikube CA
    Write-Host "  - Signing certificate with Minikube CA..."
    & openssl x509 -req -in "$USER_DIR\$USERNAME.csr" `
        -CA $CA_CERT -CAkey $CA_KEY -CAcreateserial `
        -out "$USER_DIR\$USERNAME.crt" -days 365

    if ($LASTEXITCODE -ne 0) {
        Write-Host "    ERROR: Failed to sign certificate" -ForegroundColor Red
        continue
    }

    # 4. Add user to kubeconfig
    Write-Host "  - Adding to kubeconfig..."
    kubectl config set-credentials $USERNAME `
        --client-certificate="$USER_DIR\$USERNAME.crt" `
        --client-key="$USER_DIR\$USERNAME.key" `
        --embed-certs=true

    # 5. Create context
    Write-Host "  - Creating context..."
    kubectl config set-context "${USERNAME}-context" `
        --cluster=minikube `
        --user=$USERNAME

    Write-Host "  ✅ $USERNAME created successfully" -ForegroundColor Green
}

Write-Host "`n============================================"
Write-Host "SUMMARY"
Write-Host "============================================"

Write-Host "`nUsers in kubeconfig:" -ForegroundColor Cyan
kubectl config get-users

Write-Host "`nContexts:" -ForegroundColor Cyan
kubectl config get-contexts

Write-Host "`nCertificate files saved in: $USER_DIR" -ForegroundColor Yellow