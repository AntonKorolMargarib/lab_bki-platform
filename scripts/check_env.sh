#!/bin/bash
echo "=== Environment Check ==="

# Docker
echo -n "Docker: "
docker --version 2>/dev/null && echo "OK" || echo "FAIL"

# Docker Compose
echo -n "Docker Compose: "
docker compose version 2>/dev/null && echo "OK" || echo "FAIL"

# Ansible
echo -n "Ansible: "
ansible --version 2>/dev/null | head -1 || echo "FAIL"

# Python Docker SDK
echo -n "Python Docker SDK: "
python3 -c "import docker; print('OK v' + docker.__version__)" 2>/dev/null || echo "FAIL"

# RAM доступная WSL2
echo -n "Available RAM: "
free -h | awk '/^Mem:/ {print $2}'

# Диск
echo -n "Free disk (home): "
df -h ~ | awk 'NR==2 {print $4}'

# Сетевой доступ
echo -n "Internet access: "
curl -s --max-time 3 https://registry-1.docker.io/v2/ > /dev/null && echo "OK" || echo "FAIL"

echo "========================"
