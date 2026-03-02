# ============================================================
# BKI Platform — PostgreSQL + Patroni Node
# Base: Ubuntu 22.04 (совпадает с нашей WSL средой — удобно для отладки)
# Не используем официальный postgres:16 образ потому что нам нужно
# установить Patroni и pgBackRest, а в официальном образе это сложнее
# ============================================================
FROM ubuntu:22.04

ARG PG_VERSION=16
ENV PG_VERSION=${PG_VERSION}
ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=ru_RU.UTF-8
ENV LC_ALL=ru_RU.UTF-8

# PATH — чтобы не писать полный путь к pg_ctl, psql и т.д.
ENV PATH="/usr/lib/postgresql/${PG_VERSION}/bin:${PATH}"
ENV PGDATA=/data/patroni

# ============================================================
# Шаг 1: Локаль (важно для БКИ — русские имена, сортировка)
# ============================================================
RUN apt-get update && apt-get install -y locales \
    && locale-gen ru_RU.UTF-8 \
    && update-locale LANG=ru_RU.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

# ============================================================
# Шаг 2: Системные зависимости
# ============================================================
RUN apt-get update && apt-get install -y \
    # Базовые утилиты
    curl \
    wget \
    vim \
    htop \
    jq \
    less \
    procps \
    # Сетевые утилиты (диагностика в prod)
    net-tools \
    iputils-ping \
    dnsutils \
    # Python (нужен для Patroni)
    python3 \
    python3-pip \
    python3-psycopg2 \
    # SSL
    openssl \
    ca-certificates \
    # Для pgBackRest
    libssl-dev \
    libxml2 \
    gettext-base \
    # <-- ДОБАВИТЬ: содержит envsubst
    && rm -rf /var/lib/apt/lists/*

# ============================================================
# Шаг 3: Репозиторий PostgreSQL
# Официальный PGDG репозиторий — всегда свежие версии
# Не используем ubuntu apt — там старые версии
# ============================================================
RUN curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc \
        | gpg --dearmor -o /etc/apt/trusted.gpg.d/postgresql.gpg \
    && echo "deb http://apt.postgresql.org/pub/repos/apt jammy-pgdg main" \
        > /etc/apt/sources.list.d/pgdg.list

# ============================================================
# Шаг 4: PostgreSQL + расширения
# ============================================================
RUN apt-get update && apt-get install -y \
    postgresql-${PG_VERSION} \
    postgresql-contrib-${PG_VERSION} \
    # pg_stat_statements — must have для мониторинга запросов
    # (включён в contrib, просто перечисляем явно для понимания)
    # pgBackRest — инструмент резервного копирования
    pgbackrest \
    && rm -rf /var/lib/apt/lists/*

# ============================================================
# Шаг 5: Patroni и зависимости
# Устанавливаем через pip — там свежее чем в apt
# ============================================================
RUN pip3 install --no-cache-dir \
    # Patroni с поддержкой etcd3
    "patroni[etcd3]==3.3.0" \
    # psycopg2 — Python драйвер PostgreSQL (нужен Patroni)
    psycopg2-binary \
    # pg_activity — top-подобный монитор для PostgreSQL
    pg_activity \
    # Утилита для работы с etcd из командной строки
    python-etcd

# ============================================================
# Шаг 6: Директории и права
# ============================================================
RUN mkdir -p \
        /data/patroni \
        /var/log/postgresql \
        /etc/patroni \
        /etc/ssl/bki \
        /var/lib/pgbackrest \
    # Всё принадлежит postgres — он запускает и PG и Patroni
    && chown -R postgres:postgres \
        /data \
        /var/log/postgresql \
        /etc/patroni \
        /var/lib/pgbackrest \
    # Директория данных — строгие права (требование PostgreSQL)
    && chmod 700 /data/patroni \
    # SSL директория — postgres читает сертификаты
    && chown -R postgres:postgres /etc/ssl/bki \
    && chmod 750 /etc/ssl/bki

# ============================================================
# Шаг 7: Скрипт запуска
# Patroni сам инициализирует кластер при первом запуске
# ============================================================
COPY --chown=postgres:postgres entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Переключаемся на postgres — никогда не запускаем БД от root
USER postgres

WORKDIR /data

# Порты:
# 5432 — PostgreSQL
# 8008 — Patroni REST API
EXPOSE 5432 8008

ENTRYPOINT ["/entrypoint.sh"]
