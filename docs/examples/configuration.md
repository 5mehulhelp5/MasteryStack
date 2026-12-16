# Configuration examples

## Set the default PHP version and create a site

```bash
./masterystack php 8.3
./masterystack site add shop.test magento 8.3 shop
```

The default applies when the PHP argument is omitted from `site add`. Existing sites keep the PHP version they were created with.

## Install a new Magento 2 store in one command

```bash
./masterystack magento new 2.4.8 "My Shop"
./masterystack magento new 2.4.8 "My Shop" demo   # with sample data
```

The command prompts for Magento Marketplace keys if they are not in `.env`. It creates the vhost, database, installs Magento, sets the store name and prints the admin login.

## Enable OpenSearch for Magento

```bash
./masterystack search opensearch
```

Magento install flags:

```text
--search-engine=opensearch \
--opensearch-host=opensearch \
--opensearch-port=9200 \
--opensearch-index-prefix=magento2
```

For Elasticsearch instead:

```bash
./masterystack search elasticsearch
```

```text
--search-engine=elasticsearch8 \
--elasticsearch-host=elasticsearch \
--elasticsearch-port=9200 \
--elasticsearch-index-prefix=magento2
```

## Enable Redis for Laravel

```bash
./masterystack optional redis up
```

Laravel `.env`:

```dotenv
REDIS_CLIENT=phpredis
REDIS_HOST=redis
REDIS_PASSWORD=redis
REDIS_PORT=6379
```

## Node frontend build

```bash
./bin/mastery node myapp npm ci
./bin/mastery node myapp npm run build
```

The Node container starts on demand; it does not need to be running before the command.

## Apply a performance profile

```bash
./masterystack profile balanced
./masterystack restart
```

`restart` covers core services. If you changed search limits, restart search explicitly:

```bash
./masterystack search off
./masterystack search opensearch
```

## Change local ports

Edit `.env`:

```dotenv
HTTP_PORT=8088
MYSQL80_PORT=3390
PHPMYADMIN_PORT=8081
```

Then apply the change:

```bash
./masterystack restart
```

If the change affects optional services, stop and start the matching service:

```bash
./masterystack optional redis down
./masterystack optional redis up
```

## Use a different timezone or upload limit

```dotenv
# .env
NGINX_CLIENT_MAX_BODY_SIZE=512M
NGINX_FASTCGI_READ_TIMEOUT=900s
```

The Nginx common config is rendered from `config/nginx/templates/00-common.conf.tpl` by the CLI. Do not edit the generated `config/nginx/conf.d/00-common.conf` directly.
