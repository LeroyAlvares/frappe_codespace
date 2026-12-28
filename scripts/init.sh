#!/bin/bash
set -e

if [[ -d /workspace/frappe-bench/apps/frappe ]]; then
    echo "Bench already exists, skipping init"
    exit 0
fi

cd /workspace

bench init \
  --ignore-exist \
  --skip-redis-config-generation \
  --frappe-branch version-16 \
  frappe-bench

cd frappe-bench

bench set-mariadb-host mariadb
bench set-redis-cache-host redis-cache:6379
bench set-redis-queue-host redis-queue:6379

sed -i '/redis/d' ./Procfile

#bench new-site dev.localhost \
#  --db-root-password 123 \
#  --admin-password admin \
#  --mariadb-user-host-login-scope='%'

#bench --site dev.localhost set-config developer_mode 1
#bench --site dev.localhost clear-cache
#bench use dev.localhost
