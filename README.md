<h1 align="center">
  <img src="docs/images/header.png" alt="MasteryStack — One stack. All your projects." width="100%">
</h1>

<p align="center">
  A modular Docker Compose development environment for Magento 2, Laravel, Symfony, WordPress, custom PHP, and modern frontend work.<br>
  Built by <a href="https://github.com/Magento-Mastery">Magento Mastery</a>.
</p>

<p align="center">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-047857.svg"></a>
  <a href="https://github.com/Magento-Mastery/MasteryStack/actions/workflows/compose-validate.yml"><img alt="CI" src="https://github.com/Magento-Mastery/MasteryStack/actions/workflows/compose-validate.yml/badge.svg"></a>
  <a href="https://docs.docker.com/compose/"><img alt="Docker Compose v2" src="https://img.shields.io/badge/Docker%20Compose-v2-2496ED?logo=docker&logoColor=white"></a>
  <a href="https://www.php.net/"><img alt="PHP 8.2–8.5" src="https://img.shields.io/badge/PHP-8.2%20%7C%208.3%20%7C%208.4%20%7C%208.5-777BB4?logo=php&logoColor=white"></a>
  <a href="CONTRIBUTING.md"><img alt="PRs welcome" src="https://img.shields.io/badge/PRs-welcome-047857.svg"></a>
</p>

<p align="center">
  <a href="#why-masterystack">Why MasteryStack</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#service-urls">Services</a> ·
  <a href="#dashboard">Dashboard</a> ·
  <a href="#php-version-management">PHP versions</a> ·
  <a href="#magento-2-compatibility">Magento</a> ·
  <a href="#troubleshooting">Troubleshooting</a> ·
  <a href="#contributing">Contributing</a>
</p>

> **Local development only.** MasteryStack is tuned for developer workstations. It disables service security for convenience, exposes a Docker-socket admin UI, and is not a production deployment template. See [SECURITY.md](SECURITY.md).

## Why MasteryStack

Stop rebuilding the same local PHP stack for every project. MasteryStack gives you one isolated Docker environment with the services Magento, Laravel, Symfony, WordPress, and custom PHP projects actually need — plus the tooling around them.

- **One stack, many projects.** Every site gets its own Nginx vhost, document root, and PHP-FPM upstream.
- **Multiple PHP versions at once.** Run PHP 8.2, 8.3, 8.4, and 8.5 side by side and choose per site.
- **Magento-ready.** Magento 2 Nginx rules, MySQL 8.0/8.4, OpenSearch and Elasticsearch images with ICU/phonetic plugins, Redis/Valkey, RabbitMQ, and Xdebug.
- **Developer ownership.** PHP-FPM runs as your host UID/GID, so files in `data/` stay yours.
- **Fast to reset, safe to share.** Projects live in `data/`, databases and search indexes live in named volumes, and secrets live in a gitignored `.env`.
- **Optional by default.** Search, Redis, RabbitMQ, Valkey, MailHog, and Node tooling stay stopped until you ask for them.

## Dashboard

`http://localhost` serves a read-only console for the stack. It refreshes every 15 seconds while visible, includes a manual refresh button, filters sites and databases, and copies connection details. The PHP section switches between all four runtimes and marks extensions missing from the selected one. Sites show live health: PHP upstream state, document-root existence, and the vhost HTTP response. Services that need attention include copyable logs and start commands for their Compose group. The page only displays commands; it never executes them.

<p align="center">
  <img src="docs/images/dashboard.png" alt="MasteryStack dashboard showing service health, services, PHP runtime, databases, and sites" width="960">
</p>

See [docs/dashboard.md](docs/dashboard.md) for data sources, security boundaries, and verification.

## Screenshots

| Portainer | OpenSearch Dashboards | Kibana |
|---|---|---|
| ![Portainer](docs/images/portainer-dashboard.png) | ![OpenSearch Dashboards](docs/images/opensearch-dashboards.png) | ![Kibana](docs/images/kibana.png) |

See the [five-minute demo](docs/demo.md) for a guided walkthrough.

## Supported technologies

| Platform | Recommended PHP | Database | Search | Notes |
|---|---|---|---|---|
| **Magento Open Source 2.4.8** | 8.3 / 8.4 | MySQL 8.4 | OpenSearch 2.19 | Primary Magento target in this stack |
| Magento Open Source 2.4.7 | 8.2 / 8.3 | MySQL 8.0 | Elasticsearch 8.x or OpenSearch 2.x | Use `mysql80` |
| Magento Open Source 2.4.9 | 8.5 | MySQL 8.4 | OpenSearch 3.x | Set `OS_VERSION` to a 3.x release and rebuild |
| Laravel 10–12 | 8.2–8.5 | MySQL 8.0 / 8.4 | Optional | Redis, queues, Mailpit included |
| Symfony 6.4 / 7.x | 8.2–8.5 | MySQL 8.0 / 8.4 | Optional | Use the Symfony vhost template |
| WordPress 6.x | 8.2 / 8.3 | MySQL 8.0 / 8.4 | — | Uploads protected by the Nginx template |
| Custom PHP | 8.2–8.5 | MySQL 8.0 / 8.4 | Optional | Generic front-controller template |
| Node.js tooling | Node 22.23.5 | — | — | Vite, npm, and frontend builds |

Magento 2.4.6 requires PHP 8.1, which is not included. Use a supported PHP version and confirm the exact matrix against Adobe's requirements for your Magento release.

## Architecture

```mermaid
flowchart LR
  Browser[Browser] --> Nginx[Nginx :80]
  Nginx --> PHP[PHP-FPM 8.2 / 8.3 / 8.4 / 8.5]
  Nginx --> Data[(data/ projects)]
  PHP --> Data
  PHP --> MySQL[(MySQL 8.0 / 8.4)]
  PHP --> Mailpit[Mailpit SMTP / UI]
  PHP --> Cache[Redis / Valkey]
  PHP --> Queue[RabbitMQ]
  PHP --> Search[OpenSearch / Elasticsearch]
  Node[Node tooling] --> Data
  Portainer[Portainer] --> Docker[Docker socket]
```

**Request flow:** browser → Nginx vhost (`config/nginx/conf.d/<domain>.conf`) → PHP-FPM service (`php82`–`php85`) → project in `/var/www/<project>`.
The built-in dashboard is served for `localhost` and `127.0.0.1`; any other unmatched host returns `404`.

**Service discovery:** containers talk over the `local` Docker network by service name (`mysql80`, `mysql84`, `redis`, `mailpit`, `opensearch`, `elasticsearch`). See [Architecture overview](docs/architecture/overview.md) for the full component map.

## Requirements

| Requirement | Details |
|---|---|
| Docker Engine + Compose v2 | `docker compose`, not legacy `docker-compose` |
| Linux | `/etc/hosts` automation for `site add` uses `sudo` |
| Git | To clone the repository |
| Free port 80 | Or set a different `HTTP_PORT` in `.env` |
| 8 GB RAM recommended | More if you run Magento plus a search engine; limits are configurable |

## Quick start

```bash
git clone https://github.com/Magento-Mastery/MasteryStack.git
cd MasteryStack
./masterystack validate
./masterystack install
./masterystack start
./masterystack status
```

`install` creates `.env` from `.env.example`, checks Docker, and builds the core images. The first build takes a few minutes. Before the first `start`, set a strong `MYSQL_ROOT_PASSWORD` (and the optional service passwords) in `.env`.

### Create your first site

```bash
mkdir -p data/demo/public
cat > data/demo/public/index.php <<'PHP'
<?php
echo "MasteryStack is running on PHP " . PHP_VERSION;
PHP

./masterystack site add demo.test custom 8.3 demo
curl -s http://demo.test/
```

Expected output:

```text
MasteryStack is running on PHP 8.3.x
```

`site add` creates the Nginx vhost, adds `127.0.0.1 demo.test` to `/etc/hosts`, and reloads Nginx. If you changed `HTTP_PORT`, append it to the URL.

For a longer tour, see [docs/demo.md](docs/demo.md).

## Service URLs

All services bind to `127.0.0.1` by default.

| Service | URL / address | Start with |
|---|---|---|
| Dashboard | `http://localhost` (`HTTP_PORT`, default 80) | `./masterystack start` |
| Nginx | `http://<site>.test` (`HTTP_PORT`, default 80) | `./masterystack start` |
| phpMyAdmin | `http://127.0.0.1:8080` | `./masterystack start` |
| Portainer CE | `https://127.0.0.1:9443` | `./masterystack start` |
| Mailpit UI | `http://127.0.0.1:8025` | `./masterystack start` |
| Mailpit SMTP | `127.0.0.1:1025` | `./masterystack start` |
| MySQL 8.0 | `127.0.0.1:3380` | `./masterystack start` |
| MySQL 8.4 | `127.0.0.1:3384` | `./masterystack start` |
| OpenSearch | `http://127.0.0.1:9201` | `./masterystack search opensearch` |
| OpenSearch Dashboards | `http://127.0.0.1:5601` | `./masterystack search opensearch` |
| Elasticsearch | `http://127.0.0.1:9200` | `./masterystack search elasticsearch` |
| Kibana | `http://127.0.0.1:5602` | `./masterystack search elasticsearch` |
| Redis | `127.0.0.1:6379` | `./masterystack optional redis up` |
| RabbitMQ AMQP | `127.0.0.1:5672` | `./masterystack optional rabbitmq up` |
| RabbitMQ Management | `http://127.0.0.1:15672` | `./masterystack optional rabbitmq up` |
| Valkey | `127.0.0.1:6380` | `./masterystack optional valkey up` |
| Node dev server | `http://127.0.0.1:5173` | `./bin/mastery node <folder> ...` |
| MailHog UI | `http://127.0.0.1:8026` | `./masterystack optional mailhog up` |

Default credentials:

- MySQL root password: `MYSQL_ROOT_PASSWORD` from `.env` (default `change-me` — change it before first start).
- Redis password: `REDIS_PASSWORD` (default `redis`).
- RabbitMQ: `RABBITMQ_USER` / `RABBITMQ_PASSWORD` (default `mastery` / `mastery`).
- Valkey password: `VALKEY_PASSWORD` (default `valkey`).

## CLI

Use `./masterystack` for day-to-day work; `./bin/mastery` exposes the lower-level helpers. Run either from the repository root.

| Command | Purpose |
|---|---|
| `./masterystack install` | Check dependencies, create `.env`, build core images |
| `./masterystack start` | Start core services |
| `./masterystack stop` | Stop core services (optional services stay running) |
| `./masterystack restart` | Restart core services |
| `./masterystack status` | Show services and health |
| `./masterystack logs [service]` | Follow logs (all core services, or one service) |
| `./masterystack validate` | Validate Docker, `.env`, ports, and Compose config |
| `./masterystack php <8.2\|8.3\|8.4\|8.5>` | Set the default PHP version for new sites |
| `./masterystack site add <domain> <type> [php] [folder]` | Create an Nginx vhost and `/etc/hosts` entry |
| `./masterystack magento new <version> <store-name> [demo]` | Install a new Magento 2 store in one command |
| `./masterystack site rm <domain>` | Remove a vhost and hosts entry |
| `./masterystack search <opensearch\|elasticsearch\|all\|off>` | Manage search services |
| `./masterystack optional <redis\|rabbitmq\|valkey\|mailhog\|node> <up\|down>` | Manage optional services |
| `./masterystack db backup <server> <db> [file]` | Back up a database |
| `./masterystack db restore <server> <db> <file>` | Restore a database |

Advanced helpers:

```bash
./bin/mastery up [service...]
./bin/mastery build [service...]
./bin/mastery exec 8.3 shop composer install
./bin/mastery sh 8.4 shop
./bin/mastery node shop npm ci
./bin/mastery node shop npm run build
./bin/mastery db create mysql80 shop
./bin/mastery db import mysql80 shop dump/shop.sql.gz
./bin/mastery site add shop.test magento 8.4 shop
./bin/mastery search up opensearch
```

`./bin/dev` is a legacy compatibility helper. New work should use `./masterystack` or `./bin/mastery`.

## PHP version management

All four PHP versions are available at the same time:

```bash
./masterystack php 8.4                     # default for future site add calls
./masterystack site add api.test laravel 8.4 api
./masterystack site add legacy.test custom 8.2 legacy
```

Each vhost points at a specific FPM service (`php82`, `php83`, `php84`, or `php85`). You can verify the selected version:

```bash
./bin/mastery exec 8.4 api php -v
./bin/mastery exec 8.3 api php -m
```

Included extensions: `bcmath calendar exif gd intl mysqli opcache pcntl pdo_mysql redis soap sockets sodium xsl zip`, plus Xdebug. Composer 2.11.3 and Node 20.19.2/npm 9.2.0 are preinstalled in the PHP images.

PHP settings are layered: `config/php/php.ini` (shared) + `config/php/<version>/php.ini` (per-version), with runtime overrides for `PHP_MEMORY_LIMIT`, `PHP_MAX_EXECUTION_TIME`, and `XDEBUG_MODE`.

### Xdebug

```bash
# .env
XDEBUG_MODE=debug
```

Configure your IDE to listen on port `9003`. Trigger a debug session per request with `XDEBUG_TRIGGER=1`; the client host is `host.docker.internal`.

## Magento 2 compatibility

MasteryStack ships the services Magento needs, but Magento's requirements change by release. Confirm the exact matrix for the Magento version you install.

| Magento | PHP | MySQL | Search | Stack notes |
|---|---|---|---|---|
| 2.4.7 | 8.2, 8.3 | 8.0 | Elasticsearch 8.x or OpenSearch 2.x | Use `mysql80`; set `ES_VERSION=7.17.25` if you specifically need ES 7 |
| 2.4.8 | 8.3, 8.4 | 8.4 | OpenSearch 2.19 | Default `OS_VERSION=2.19.0` matches the initial 2.4.8 line |
| 2.4.9 | 8.5 | 8.4 | OpenSearch 3.x | Set `OS_VERSION` to a 3.x release and rebuild `opensearch` |

### Install Magento 2 in one command

```bash
./masterystack magento new 2.4.8 "My Shop"        # no sample data
./masterystack magento new 2.4.8 "My Shop" demo   # with sample data
```

The command asks for your Magento Marketplace keys on first use (create them at <https://composer.magento.com>) and can save them to `.env` as `MAGENTO_PUBLIC_KEY` / `MAGENTO_PRIVATE_KEY`.

It then does all of this:

- Picks PHP, MySQL and OpenSearch from the version table below.
- Builds missing images and starts the needed services.
- Downloads Magento with Composer into `data/<store-slug>`.
- Creates the vhost `http://<store-slug>.test`, the `/etc/hosts` entry and the database.
- Runs `setup:install`, sets the store name, installs sample data when `demo` is given, sets developer mode, reindexes and flushes the cache.
- Prints the store URL, admin URL and admin login. The default admin login is `admin` / `Admin123!` / `admin@example.com`.

Override defaults with env vars: `MAGENTO_ADMIN_USER`, `MAGENTO_ADMIN_PASSWORD`, `MAGENTO_ADMIN_EMAIL`, `MAGENTO_DOMAIN`, `MAGENTO_FOLDER`.

Manual install flags (if you prefer to run `setup:install` yourself):

```bash
# OpenSearch (Magento 2.4.8 default target)
bin/magento setup:install ... \
  --search-engine=opensearch \
  --opensearch-host=opensearch \
  --opensearch-port=9200 \
  --opensearch-index-prefix=magento2

# Elasticsearch 8.x (Magento 2.4.7)
bin/magento setup:install ... \
  --search-engine=elasticsearch8 \
  --elasticsearch-host=elasticsearch \
  --elasticsearch-port=9200 \
  --elasticsearch-index-prefix=magento2
```

For a Magento 2.4.9 store, set `OS_VERSION` to a supported 3.x release, run `./bin/mastery build opensearch`, then start search with `./masterystack search opensearch`.

## Working with services

### Databases

MySQL 8.0 is the default database; MySQL 8.4 is available for Magento 2.4.8+ and newer apps. Both use `utf8mb4`, persistent volumes, and `dump/` mounted at `/dump`.

| From | Host | Port |
|---|---|---|
| Host | `127.0.0.1` | `MYSQL80_PORT` (3380) / `MYSQL84_PORT` (3384) |
| Containers | `mysql80` / `mysql84` | `3306` |

```bash
./bin/mastery db create mysql80 shop
./bin/mastery db import mysql80 shop dump/shop.sql.gz
./bin/mastery db export mysql84 api
./bin/mastery db cli mysql80 shop
```

Standalone scripts are available at `scripts/db-backup.sh` and `scripts/db-restore.sh`. Initialization scripts placed in `config/mysql/init/80` or `config/mysql/init/84` run only when the database volume is first created.

### Search

```bash
./masterystack search opensearch
./masterystack search elasticsearch
./masterystack search all
./masterystack search off
```

Search services are optional profiles in `compose/search.yml`. Both include the ICU and phonetic plugins used by Magento.

### Redis, RabbitMQ, Valkey, MailHog, Node

```bash
./masterystack optional redis up
./masterystack optional redis down
./masterystack optional rabbitmq up
./masterystack optional valkey up
./masterystack optional mailhog up
```

Optional services live in `compose/optional.yml`; `mailhog` and `node` are profiles in the core Compose file. `./masterystack stop` does not stop optional services — use the matching `down` command.

### Email

Mailpit catches mail from PHP `mail()` and common frameworks at `mailpit:1025`. The web UI is at `http://127.0.0.1:8025`.

```dotenv
# Laravel
MAIL_MAILER=smtp
MAIL_HOST=mailpit
MAIL_PORT=1025
MAIL_USERNAME=null
MAIL_PASSWORD=null
MAIL_ENCRYPTION=null
```

```dotenv
# Symfony
MAILER_DSN=smtp://mailpit:1025
```

MailHog is available as a compatibility profile. PHP images relay sendmail to Mailpit, so point your app at Mailpit unless you override `/etc/msmtprc`.

### Node.js tooling

```bash
./bin/mastery node shop npm ci
./bin/mastery node shop npm run build
./bin/mastery node shop npm run dev -- --host 0.0.0.0
```

Node runs as your host UID/GID, shares `data/` with PHP and Nginx, and exposes `NODE_PORT` (default 5173) for dev servers. `NODE_VERSION` is pinned to `22.23.5` in `.env.example`; override it to test another Node image.

## Configuration

- `.env` is created from `.env.example` and is gitignored. Never commit it.
- `data/` holds projects and `dump/` holds SQL dumps; both are gitignored.
- Apply a resource profile with `./masterystack profile <lightweight|balanced|high-performance>`.
- Per-service configuration lives in `config/` and is documented in [Configuration examples](docs/examples/configuration.md).
- Full environment variable reference: [`.env.example`](.env.example).

## Updating

For a 1.0.x checkout, pull the release, rebuild, and restart:

```bash
git pull
./masterystack install
./masterystack start
```

To refresh the pinned base images and rebuild custom images:

```bash
docker compose -f docker-compose.yml -f compose/search.yml \
  --profile opensearch --profile elasticsearch pull --ignore-buildable
docker compose -f docker-compose.yml -f compose/search.yml \
  --profile opensearch --profile elasticsearch build --pull
./bin/mastery up
```

To move between releases, follow [Upgrade instructions](docs/UPGRADING.md). When switching search engine majors, remove the old search volume first (this deletes the index):

```bash
./bin/mastery search down all
docker volume rm mastery-stack_es_data mastery-stack_os_data
```

## Troubleshooting

| Problem | Fix |
|---|---|
| `port is already allocated` | Stop the host service using the port, or change the matching variable in `.env` and restart. |
| Site returns `404` | Run `./masterystack site add ...`, confirm the domain is in `/etc/hosts`, then check `./masterystack logs nginx`. |
| `site add` fails on `/etc/hosts` | It requires `sudo` and a Linux host. |
| Permission denied writing in `data/` | Ensure `HOST_UID`/`HOST_GID` match `id -u`/`id -g`, then rebuild the PHP image: `./bin/mastery build php83`. |
| Docker daemon not reachable | Start Docker, then run `./masterystack validate`. |
| phpMyAdmin unreachable | Confirm `./masterystack status` shows the service healthy and port 8080 is free; change `PHPMYADMIN_PORT` in `.env` if needed. |
| Portainer not loading | Wait for first-boot initialization. Use `https://127.0.0.1:9443` and accept the self-signed certificate. |
| Magento search errors | Run one search engine, match it to your Magento release, then `bin/magento indexer:reindex`. |
| Low memory | Start only one search engine, stop unused PHP services, or apply the `lightweight` profile. |
| Need a clean slate | `./masterystack stop` is non-destructive. See [Reset services or volumes](docs/guide/troubleshooting.md#reset-services-or-volumes-destructive) before deleting data. |

More: [Troubleshooting guide](docs/guide/troubleshooting.md).

## Documentation

- [Installation on Ubuntu](docs/guide/installation-ubuntu.md)
- [Five-minute demo](docs/demo.md)
- [Architecture overview](docs/architecture/overview.md)
- [Service reference](docs/reference/services.md)
- [Configuration examples](docs/examples/configuration.md)
- [Optional services](docs/optional-services.md)
- [Frontend and email](docs/frontend-email.md)
- [Performance tuning](docs/performance.md)
- [Portainer](docs/portainer.md)
- [Troubleshooting](docs/guide/troubleshooting.md)
- [Tested dependency versions](docs/dependencies.md)
- [Upgrade instructions](docs/UPGRADING.md)
- [Known limitations](docs/KNOWN-LIMITATIONS.md)

## Contributing

Contributions are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md). Security issues should be reported privately as described in [SECURITY.md](SECURITY.md).

Before opening a pull request:

```bash
docker compose --env-file .env.example -f docker-compose.yml config --quiet
bash -n masterystack bin/mastery bin/dev install.sh start.sh stop.sh scripts/*.sh \
  tests/integration/run.sh tests/integration/lib/common.sh
shellcheck -S warning masterystack bin/mastery bin/dev scripts/*.sh install.sh start.sh stop.sh \
  tests/integration/run.sh tests/integration/lib/common.sh
shellcheck -s sh config/php/docker-entrypoint.sh
```

## License

[MIT](LICENSE) © Magento Mastery
