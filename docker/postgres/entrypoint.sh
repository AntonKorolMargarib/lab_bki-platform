#!/bin/bash
# ============================================================
# Entrypoint для PostgreSQL + Patroni ноды
# ============================================================
set -euo pipefail

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Starting BKI node: ${PATRONI_NAME:-unknown}"


# ============================================================
# Проверяем сертификаты (они должны прийти через volume)
# Если файлов нет — контейнер не стартует с понятной ошибкой
# ============================================================
echo "Checking TLS certificates..."
for f in /etc/ssl/bki/ca.crt /etc/ssl/bki/server.crt /etc/ssl/bki/server.key; do
    if [ ! -f "$f" ]; then
        echo "ERROR: Certificate file not found: $f"
        echo "Make sure ssl/ directory is mounted correctly in docker-compose.yml"
        exit 1
    fi
done

echo "TLS certificates OK"


# ============================================================
# Проверяем наличие конфига Patroni
# ============================================================
if [ ! -f /etc/patroni/patroni.yml ]; then
    echo "ERROR: /etc/patroni/patroni.yml not found!"
    exit 1
fi

# ============================================================
# Подставляем переменные окружения в конфиг Patroni
# envsubst заменяет ${ПЕРЕМЕННАЯ} → реальное значение из .env
# Результат пишем во временный файл (оригинал остаётся чистым)
# ============================================================
if command -v envsubst &> /dev/null; then
    envsubst < /etc/patroni/patroni.yml > /tmp/patroni_resolved.yml
    PATRONI_CONFIG=/tmp/patroni_resolved.yml
    echo "Config substituted successfully"
else
    # envsubst не установлен — используем оригинал (пароли не подставятся!)
    echo "WARNING: envsubst not found, using raw config"
    PATRONI_CONFIG=/etc/patroni/patroni.yml
fi

# ============================================================
# Ждём etcd по HTTP (не HTTPS — etcd без TLS в нашей лабе)
# Проверяем все три ноды — кластер нужен для кворума
# ============================================================
# СТАЛО — используем правильный health endpoint:
echo "Waiting for etcd cluster to be ready..."
ETCD_READY=false

for i in $(seq 1 40); do
    # /health — корректный REST endpoint для etcd v3
    if curl -sf "http://etcd1:2379/health" > /dev/null 2>&1; then
        ETCD_READY=true
        echo "etcd cluster is ready!"
        break
    fi
    echo "  attempt $i/40, etcd not ready yet, waiting 3s..."
    sleep 3
done

if [ "$ETCD_READY" = false ]; then
    echo "ERROR: etcd not available after 40 attempts"
    exit 1
fi

# ============================================================
# Небольшая пауза — даём etcd стабилизироваться
# Это важно при первом запуске когда все три ноды стартуют одновременно
# ============================================================
sleep 2

# ============================================================
# Запускаем Patroni
# exec заменяет текущий процесс — сигналы (SIGTERM, SIGINT)
# будут доставлены напрямую Patroni, не оболочке
# Это важно для graceful shutdown
# ============================================================
echo "Starting Patroni with config: $PATRONI_CONFIG"
exec patroni "$PATRONI_CONFIG"