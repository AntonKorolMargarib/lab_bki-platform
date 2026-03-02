#!/bin/bash
# Генерация PKI инфраструктуры для BKI Platform
# Все сертификаты создаются в директории ssl/

set -euo pipefail

# ============================================================
# Цвета и вспомогательные функции
# ============================================================
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log()  { echo -e "${GREEN}[PKI]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
fail() { echo -e "${RED}[FAIL]${NC} $1"; exit 1; }

# ============================================================
# Директории
# ============================================================
SSL_DIR="$(cd "$(dirname "$0")/.." && pwd)/ssl"
CA_DIR="$SSL_DIR/ca"
CERTS_DIR="$SSL_DIR/certs"
PRIVATE_DIR="$SSL_DIR/private"

mkdir -p "$CA_DIR" "$CERTS_DIR" "$PRIVATE_DIR"

# Защищаем директорию с приватными ключами
chmod 700 "$PRIVATE_DIR"

log "SSL directory: $SSL_DIR"

# ============================================================
# Параметры сертификатов
# Срок действия: CA — 10 лет, остальные — 2 года
# В prod: CA — 10 лет, серверные — 1 год с автообновлением
# ============================================================
CA_DAYS=3650
CERT_DAYS=730
COUNTRY="RU"
STATE="Moscow"
CITY="Moscow"
ORG="BKI Platform"
CA_CN="BKI Root CA"

# ============================================================
# OpenSSL конфиг для Subject Alternative Names (SAN)
# ВАЖНО: современные браузеры и клиенты требуют SAN
# CN без SAN — устаревший стандарт, отвергается
# ============================================================

# Конфиг для CA
cat > "$CA_DIR/ca.cnf" << 'CNFEOF'
[req]
default_bits       = 4096
default_md         = sha256
distinguished_name = req_distinguished_name
x509_extensions    = v3_ca
prompt             = no

[req_distinguished_name]
C  = RU
ST = Moscow
L  = Moscow
O  = BKI Platform
CN = BKI Root CA

[v3_ca]
subjectKeyIdentifier   = hash
authorityKeyIdentifier = keyid:always,issuer
basicConstraints       = critical,CA:TRUE,pathlen:1
keyUsage               = critical,keyCertSign,cRLSign
CNFEOF

# Конфиг для PostgreSQL серверов
# SAN включает все три ноды + localhost для локальных подключений
cat > "$SSL_DIR/postgres.cnf" << 'CNFEOF'
[req]
default_bits       = 2048
default_md         = sha256
distinguished_name = req_distinguished_name
req_extensions     = v3_req
prompt             = no

[req_distinguished_name]
C  = RU
ST = Moscow
L  = Moscow
O  = BKI Platform
CN = postgres-server

[v3_req]
basicConstraints = CA:FALSE
keyUsage         = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth,clientAuth
subjectAltName   = @alt_names

[alt_names]
# Имена контейнеров (Docker DNS)
DNS.1 = pg-node1
DNS.2 = pg-node2
DNS.3 = pg-node3
DNS.4 = postgres
DNS.5 = localhost
# IP адреса нод в нашей сети
IP.1  = 172.20.0.20
IP.2  = 172.20.0.21
IP.3  = 172.20.0.22
IP.4  = 127.0.0.1
CNFEOF

# Конфиг для pgBouncer
cat > "$SSL_DIR/pgbouncer.cnf" << 'CNFEOF'
[req]
default_bits       = 2048
default_md         = sha256
distinguished_name = req_distinguished_name
req_extensions     = v3_req
prompt             = no

[req_distinguished_name]
C  = RU
ST = Moscow
L  = Moscow
O  = BKI Platform
CN = pgbouncer

[v3_req]
basicConstraints = CA:FALSE
keyUsage         = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth,clientAuth
subjectAltName   = @alt_names

[alt_names]
DNS.1 = pgbouncer-rw
DNS.2 = pgbouncer-ro
DNS.3 = pgbouncer
DNS.4 = localhost
IP.1  = 172.20.0.31
IP.2  = 172.20.0.32
IP.3  = 127.0.0.1
CNFEOF

# Конфиг для HAProxy
cat > "$SSL_DIR/haproxy.cnf" << 'CNFEOF'
[req]
default_bits       = 2048
default_md         = sha256
distinguished_name = req_distinguished_name
req_extensions     = v3_req
prompt             = no

[req_distinguished_name]
C  = RU
ST = Moscow
L  = Moscow
O  = BKI Platform
CN = haproxy

[v3_req]
basicConstraints = CA:FALSE
keyUsage         = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName   = @alt_names

[alt_names]
DNS.1 = haproxy
DNS.2 = localhost
IP.1  = 172.20.0.30
IP.2  = 127.0.0.1
# Windows хост — для DBeaver подключения
IP.3  = 172.20.0.1
CNFEOF

# Конфиг для ClickHouse
cat > "$SSL_DIR/clickhouse.cnf" << 'CNFEOF'
[req]
default_bits       = 2048
default_md         = sha256
distinguished_name = req_distinguished_name
req_extensions     = v3_req
prompt             = no

[req_distinguished_name]
C  = RU
ST = Moscow
L  = Moscow
O  = BKI Platform
CN = clickhouse

[v3_req]
basicConstraints = CA:FALSE
keyUsage         = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName   = @alt_names

[alt_names]
DNS.1 = clickhouse
DNS.2 = localhost
IP.1  = 172.20.0.40
IP.2  = 127.0.0.1
CNFEOF

# Конфиг для мониторинга
cat > "$SSL_DIR/monitoring.cnf" << 'CNFEOF'
[req]
default_bits       = 2048
default_md         = sha256
distinguished_name = req_distinguished_name
req_extensions     = v3_req
prompt             = no

[req_distinguished_name]
C  = RU
ST = Moscow
L  = Moscow
O  = BKI Platform
CN = monitoring

[v3_req]
basicConstraints = CA:FALSE
keyUsage         = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName   = @alt_names

[alt_names]
DNS.1 = prometheus
DNS.2 = grafana
DNS.3 = alertmanager
DNS.4 = localhost
IP.1  = 172.20.0.60
IP.2  = 172.20.0.61
IP.3  = 172.20.0.62
IP.4  = 127.0.0.1
CNFEOF

# Конфиг для клиентского сертификата (приложения, DBeaver)
cat > "$SSL_DIR/client.cnf" << 'CNFEOF'
[req]
default_bits       = 2048
default_md         = sha256
distinguished_name = req_distinguished_name
req_extensions     = v3_req
prompt             = no

[req_distinguished_name]
C  = RU
ST = Moscow
L  = Moscow
O  = BKI Platform
CN = bki-client

[v3_req]
basicConstraints = CA:FALSE
keyUsage         = critical,digitalSignature,keyEncipherment
extendedKeyUsage = clientAuth
CNFEOF

# ============================================================
# ШАГ 1: Генерируем Root CA
# ============================================================
log "Generating Root CA..."

# Приватный ключ CA (4096 bit — CA должен быть надёжнее чем серверные ключи)
openssl genrsa -out "$PRIVATE_DIR/ca.key" 4096
chmod 400 "$PRIVATE_DIR/ca.key"  # Только чтение для владельца

# Самоподписанный сертификат CA
openssl req \
    -new \
    -x509 \
    -days $CA_DAYS \
    -key "$PRIVATE_DIR/ca.key" \
    -out "$CA_DIR/ca.crt" \
    -config "$CA_DIR/ca.cnf"

chmod 444 "$CA_DIR/ca.crt"  # Читать могут все — публичный сертификат

log "Root CA created: $CA_DIR/ca.crt"

# ============================================================
# Функция для генерации серверного сертификата
# Аргументы: имя компонента, путь к конфигу
# ============================================================
generate_cert() {
    local NAME=$1
    local CNF=$2

    log "Generating certificate for: $NAME"

    # Приватный ключ
    openssl genrsa \
        -out "$PRIVATE_DIR/${NAME}.key" 2048
    chmod 400 "$PRIVATE_DIR/${NAME}.key"

    # Certificate Signing Request (CSR)
    openssl req \
        -new \
        -key "$PRIVATE_DIR/${NAME}.key" \
        -out "$SSL_DIR/${NAME}.csr" \
        -config "$CNF"

    # Подписываем CSR нашим CA
    # -extfile и -extensions — добавляем SAN из конфига
    openssl x509 \
        -req \
        -days $CERT_DAYS \
        -in "$SSL_DIR/${NAME}.csr" \
        -CA "$CA_DIR/ca.crt" \
        -CAkey "$PRIVATE_DIR/ca.key" \
        -CAcreateserial \
        -out "$CERTS_DIR/${NAME}.crt" \
        -extensions v3_req \
        -extfile "$CNF"

    # Удаляем CSR — больше не нужен
    rm "$SSL_DIR/${NAME}.csr"

    # Проверяем сертификат
    openssl verify -CAfile "$CA_DIR/ca.crt" "$CERTS_DIR/${NAME}.crt"

    log "  Created: $CERTS_DIR/${NAME}.crt"
}

# ============================================================
# ШАГ 2: Генерируем все серверные сертификаты
# ============================================================
generate_cert "postgres"   "$SSL_DIR/postgres.cnf"
generate_cert "pgbouncer"  "$SSL_DIR/pgbouncer.cnf"
generate_cert "haproxy"    "$SSL_DIR/haproxy.cnf"
generate_cert "clickhouse" "$SSL_DIR/clickhouse.cnf"
generate_cert "monitoring" "$SSL_DIR/monitoring.cnf"
generate_cert "client"     "$SSL_DIR/client.cnf"
generate_cert "etcd"       "$SSL_DIR/postgres.cnf"

# ============================================================
# ШАГ 3: Создаём combined файлы (нужны для HAProxy и pgBouncer)
# HAProxy требует сертификат + ключ в одном файле
# ============================================================
log "Creating combined cert+key files..."

cat "$CERTS_DIR/haproxy.crt" "$PRIVATE_DIR/haproxy.key" \
    > "$CERTS_DIR/haproxy-combined.pem"
chmod 400 "$CERTS_DIR/haproxy-combined.pem"

cat "$CERTS_DIR/pgbouncer.crt" "$PRIVATE_DIR/pgbouncer.key" \
    > "$CERTS_DIR/pgbouncer-combined.pem"
chmod 400 "$CERTS_DIR/pgbouncer-combined.pem"

# ============================================================
# ШАГ 4: Конвертируем клиентский сертификат в PKCS12
# Нужен для импорта в DBeaver / браузер
# ============================================================
log "Creating PKCS12 for DBeaver..."

openssl pkcs12 \
    -export \
    -out "$CERTS_DIR/client.p12" \
    -inkey "$PRIVATE_DIR/client.key" \
    -in "$CERTS_DIR/client.crt" \
    -certfile "$CA_DIR/ca.crt" \
    -passout pass:bki-client-2024

chmod 400 "$CERTS_DIR/client.p12"

# ============================================================
# ШАГ 5: Итоговый отчёт
# ============================================================
log ""
log "=== PKI Generation Complete ==="
log ""
log "Certificates created:"

for cert in "$CERTS_DIR"/*.crt; do
    NAME=$(basename "$cert")
    EXPIRY=$(openssl x509 -enddate -noout -in "$cert" | cut -d= -f2)
    log "  $NAME — expires: $EXPIRY"
done

log ""
log "CA certificate (add to trust store on Windows for DBeaver):"
log "  $CA_DIR/ca.crt"
log ""
log "Client certificate for DBeaver (PKCS12):"
log "  $CERTS_DIR/client.p12  (password: bki-client-2024)"
log ""
warn "IMPORTANT: ssl/private/ contains private keys — never commit to git!"
