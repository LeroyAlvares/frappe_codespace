# Frappe v16 on GitHub Codespaces

A development setup for Frappe `version-16`, adapted from [ankush/frappe_codespace](https://github.com/ankush/frappe_codespace) (MIT licence, keep `license.txt` in your fork).

The Codespace creates a bench automatically. **You create the site yourself.**

> For development only. It uses a simple database password, so keep forwarded ports private.

## What this setup uses

| Component | Version or value |
| --- | --- |
| Frappe | `version-16` |
| Python | 3.14 (in the `frappe/bench:latest` image) |
| Node.js | 24 (in the same image) |
| MariaDB | 11.8 |
| Redis | two containers: `redis-cache`, `redis-queue` |
| MariaDB root password | `123` |

`frappe/bench:latest` changes over time. If a future image breaks the build, check Frappe's current requirements first.

## 1. Fork and edit

1. Fork [ankush/frappe_codespace](https://github.com/ankush/frappe_codespace).
2. Replace the files below in your fork.
3. Commit the changes **before** creating the Codespace.

### `.devcontainer/devcontainer.json`

```json
{
  "name": "Frappe Bench",
  "forwardPorts": [8000, 9000, 6787],
  "remoteUser": "frappe",
  "dockerComposeFile": "./docker-compose.yml",
  "service": "frappe",
  "workspaceFolder": "/workspace/frappe-bench",
  "postCreateCommand": "bash /workspace/scripts/init.sh",
  "shutdownAction": "stopCompose",
  "customizations": {
    "vscode": {
      "settings": {
        "terminal.integrated.defaultProfile.linux": "bash",
        "debug.node.autoAttach": "disabled"
      },
      "extensions": [
        "ms-python.python",
        "ms-vscode.live-server",
        "grapecity.gc-excelviewer",
        "mtxr.sqltools",
        "mtxr.sqltools-driver-mysql"
      ]
    }
  }
}
```

### `.devcontainer/docker-compose.yml`

```yaml
services:
  mariadb:
    image: mariadb:11.8
    command:
      - --character-set-server=utf8mb4
      - --collation-server=utf8mb4_unicode_ci
      - --skip-character-set-client-handshake
      - --innodb-snapshot-isolation=OFF
    environment:
      MYSQL_ROOT_PASSWORD: 123
    volumes:
      - mariadb-data:/var/lib/mysql

  redis-cache:
    image: redis:alpine

  redis-queue:
    image: redis:alpine

  frappe:
    image: frappe/bench:latest
    command: sleep infinity
    environment:
      - SHELL=/bin/bash
    volumes:
      - ..:/workspace:cached
    working_dir: /workspace/frappe-bench
    ports:
      - 8000-8005:8000-8005
      - 9000-9005:9000-9005

volumes:
  mariadb-data:
```

### `scripts/init.sh`

```bash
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

# Use the service containers instead of localhost
bench set-mariadb-host mariadb
bench set-redis-cache-host redis://redis-cache:6379
bench set-redis-queue-host redis://redis-queue:6379

# Redis runs in its own containers, so bench should not start it
sed -i '/redis/d' ./Procfile
```

### `.vscode/launch.json` (only for the VS Code debugger)

In the last configuration, change `args` to:

```json
"args": ["start", "socketio", "watch", "schedule", "worker"]
```

## 2. Create the Codespace

1. In your fork, select **Code > Codespaces > Create codespace**.
2. Wait for setup to finish. To follow it, run **Codespaces: View Creation Log** from the command palette.

Use a new Codespace after changing these files. An old one may keep the previous database.

## 3. Create your site

Replace `mysite.localhost` and `YourAdminPassword`.

```bash
cd /workspace/frappe-bench

bench new-site mysite.localhost \
  --db-root-password 123 \
  --admin-password 'YourAdminPassword' \
  --mariadb-user-host-login-scope='%'

bench --site mysite.localhost set-config developer_mode 1
bench use mysite.localhost
```

- `--db-root-password` must match `MYSQL_ROOT_PASSWORD` in `docker-compose.yml`. It is not a new password.
- `--admin-password` is the password you choose for logging in to the site.
- `--mariadb-user-host-login-scope='%'` lets the site's database user connect from another container.
- If asked for the MySQL super user, press Enter for `root`.
- Don't commit your admin password to the repo.

## 4. Start Frappe

```bash
cd /workspace/frappe-bench
bench start
```

Open forwarded port 8000 and log in as `Administrator` with your admin password.

## Troubleshooting

### `Redis URL must specify one of the following schemes`

The Redis address is missing `redis://`. Fix it and check the result:

```bash
bench set-config -g redis_cache redis://redis-cache:6379
bench set-config -g redis_queue redis://redis-queue:6379
cat sites/common_site_config.json
```

### `Access denied for user 'root'`

The root password doesn't match the database. Use the value of `MYSQL_ROOT_PASSWORD`. At the rollback question, answer `N`, then retry.

MariaDB applies that setting only when its data volume is first created. Editing it later has no effect on an existing database.

### Site already exists after a failed attempt

Add `--force` to the `bench new-site` command. **This overwrites the site and its data**, so use it only on an unfinished site.

### Setup fails during creation

Read the last lines of the creation log. Remove any passwords before sharing them.
