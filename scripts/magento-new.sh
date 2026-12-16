#!/usr/bin/env bash
# One-command Magento 2 Open Source installer.
# Usage: ./masterystack magento new <version> <store-name> [demo]
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
cd "$ROOT"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info() { echo -e "${GREEN}[ok]${NC} $*"; }
step() { echo -e "${GREEN}==>${NC} $*"; }
warn() { echo -e "${YELLOW}[warn]${NC} $*"; }
die() { echo -e "${RED}[error]${NC} $*" >&2; exit 1; }

usage() {
  cat <<USAGE
Usage: ./masterystack magento new <version> <store-name> [demo]

  version     2.4.7, 2.4.8, 2.4.9 (patch releases like 2.4.8-p3 are accepted)
  store-name  Store name. Also used for the folder, domain and database
  demo        Optional. Install Magento sample data (default: no sample data)

Example:
  ./masterystack magento new 2.4.8 "My Shop" demo

Required in .env (prompted on first run, created at https://composer.magento.com):
  MAGENTO_PUBLIC_KEY=...
  MAGENTO_PRIVATE_KEY=...

Optional overrides: MAGENTO_ADMIN_USER, MAGENTO_ADMIN_PASSWORD,
MAGENTO_ADMIN_EMAIL, MAGENTO_DOMAIN, MAGENTO_FOLDER
USAGE
}

# --- args --------------------------------------------------------------------
if [[ ${1:-} == -h || ${1:-} == --help ]]; then usage; exit 0; fi
[[ $# -ge 1 ]] || { usage >&2; exit 1; }
[[ ${1:-} == new ]] || { usage >&2; exit 1; }
shift
if [[ ${1:-} == -h || ${1:-} == --help ]]; then usage; exit 0; fi
[[ $# -ge 2 ]] || { usage >&2; exit 1; }
version=$1; store_name=$2
[[ -n $store_name ]] || die "Store name is required."
demo=0
for arg in "${@:3}"; do
  case "$arg" in
    demo|--demo|--with-demo) demo=1 ;;
    no-demo|--no-demo) demo=0 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown argument: $arg. Run: ./masterystack magento new --help" ;;
  esac
done

[[ $store_name =~ ^[^/]+$ ]] || die "Store name must not contain '/'."

# --- environment -------------------------------------------------------------
[[ -f .env ]] || { cp .env.example .env; info "Created .env from .env.example"; }
sed -i "s/^HOST_UID=.*/HOST_UID=$(id -u)/; s/^HOST_GID=.*/HOST_GID=$(id -g)/" .env
chmod 600 .env
set -a; source .env; set +a

set_env_key() {
  local key=$1 value=$2
  if grep -q "^${key}=" .env; then
    sed -i "s|^${key}=.*|${key}=${value}|" .env
  else
    printf '%s=%s\n' "$key" "$value" >> .env
  fi
}

need_cmd() { command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1. $2"; }
need_cmd docker "Install Docker Engine first."
docker compose version >/dev/null 2>&1 || die "Docker Compose v2 required (docker compose)."
docker info >/dev/null 2>&1 || die "Docker daemon not reachable. Start Docker."

# --- version matrix ----------------------------------------------------------
# Keep aligned with the table in README.md (Magento 2 compatibility).
if [[ $version =~ ^2\.4\.7(-[A-Za-z0-9.]+)?$ ]]; then
  php_version=8.3; php_svc=php83; mysql_svc=mysql80
elif [[ $version =~ ^2\.4\.8(-[A-Za-z0-9.]+)?$ ]]; then
  php_version=8.3; php_svc=php83; mysql_svc=mysql84
elif [[ $version =~ ^2\.4\.9(-[A-Za-z0-9.]+)?$ ]]; then
  php_version=8.5; php_svc=php85; mysql_svc=mysql84
  if [[ ${OS_VERSION:-} != 3.* ]]; then
    die "Magento 2.4.9 needs OpenSearch 3.x. Set OS_VERSION to a 3.x release in .env, run ./bin/mastery build opensearch, then run this command again."
  fi
else
  die "Unsupported Magento version: $version. Supported: 2.4.7, 2.4.8, 2.4.9 (for example 2.4.8-p3)."
fi

# --- names -------------------------------------------------------------------
slug=$(printf '%s' "$store_name" | tr '[:upper:]' '[:lower:]' | sed -e 's/[^a-z0-9]\+/-/g' -e 's/^-//' -e 's/-$//')
[[ -n $slug ]] || die "Store name must contain at least one letter or number."
domain=${MAGENTO_DOMAIN:-${slug}.test}
folder=${MAGENTO_FOLDER:-$slug}
[[ $domain == *.* ]] || domain="${domain}.test"
[[ $folder =~ ^[A-Za-z0-9._-]+$ ]] || die "Folder name may only contain letters, numbers, dot, dash and underscore."
[[ $domain =~ ^[A-Za-z0-9.-]+$ ]] || die "Domain may only contain letters, numbers, dot and dash."
underscored=${slug//-/_}
db_name="magento_${underscored}"
db_name=${db_name:0:60}
index_prefix="magento_${underscored}"
index_prefix=${index_prefix:0:40}

admin_user=${MAGENTO_ADMIN_USER:-admin}
admin_password=${MAGENTO_ADMIN_PASSWORD:-Admin123!}
admin_email=${MAGENTO_ADMIN_EMAIL:-admin@example.com}

if [[ -e "data/$folder" ]] && [[ -n "$(ls -A "data/$folder" 2>/dev/null)" ]]; then
  die "data/$folder already exists and is not empty. Pick another store name or set MAGENTO_FOLDER."
fi

# --- Magento repo keys -------------------------------------------------------
if [[ -z ${MAGENTO_PUBLIC_KEY:-} || -z ${MAGENTO_PRIVATE_KEY:-} ]]; then
  [[ -t 0 ]] || die "Set MAGENTO_PUBLIC_KEY and MAGENTO_PRIVATE_KEY in .env. Create keys at https://composer.magento.com"
  warn "Magento repo keys are not set."
  echo "Create a key pair at https://composer.magento.com (public key = username, private key = password)."
  read -r -p "Magento public key: " MAGENTO_PUBLIC_KEY
  read -r -s -p "Magento private key: " MAGENTO_PRIVATE_KEY; echo
  [[ -n $MAGENTO_PUBLIC_KEY && -n $MAGENTO_PRIVATE_KEY ]] || die "Both Magento keys are required."
  read -r -p "Save the keys to .env? [Y/n] " save_keys
  if [[ ! ${save_keys:-} =~ ^[Nn]$ ]]; then
    printf '%s' "$MAGENTO_PUBLIC_KEY" | grep -qE '^[A-Za-z0-9]+$' || die "Magento public key has unexpected characters."
    printf '%s' "$MAGENTO_PRIVATE_KEY" | grep -qE '^[A-Za-z0-9]+$' || die "Magento private key has unexpected characters."
    set_env_key MAGENTO_PUBLIC_KEY "$MAGENTO_PUBLIC_KEY"
    set_env_key MAGENTO_PRIVATE_KEY "$MAGENTO_PRIVATE_KEY"
    info "Saved Magento keys to .env"
  fi
fi
printf '%s' "$MAGENTO_PUBLIC_KEY" | grep -qE '^[A-Za-z0-9]+$' || die "MAGENTO_PUBLIC_KEY has unexpected characters."
printf '%s' "$MAGENTO_PRIVATE_KEY" | grep -qE '^[A-Za-z0-9]+$' || die "MAGENTO_PRIVATE_KEY has unexpected characters."

DC=(docker compose -f docker-compose.yml -f compose/search.yml)
composer_auth=$(printf '{"http-basic":{"repo.magento.com":{"username":"%s","password":"%s"}}}' "$MAGENTO_PUBLIC_KEY" "$MAGENTO_PRIVATE_KEY")

ensure_image() {
  local image=$1 service=$2
  if ! docker image inspect "$image" >/dev/null 2>&1; then
    step "Building $image (first run can take a while)..."
    "${DC[@]}" build "$service"
  fi
}

wait_mysql() {
  local i
  for i in $(seq 1 90); do
    "${DC[@]}" exec -T "$mysql_svc" mysqladmin ping -uroot -p"$MYSQL_ROOT_PASSWORD" --silent >/dev/null 2>&1 && return 0
    sleep 2
  done
  die "$mysql_svc did not become ready."
}

wait_opensearch() {
  local i
  for i in $(seq 1 90); do
    "${DC[@]}" exec -T opensearch curl -fsS http://localhost:9200/_cluster/health >/dev/null 2>&1 && return 0
    sleep 2
  done
  die "OpenSearch did not become ready."
}

run_php() {
  "${DC[@]}" exec -T -u dev -w "/var/www/$folder" "$php_svc" "$@"
}

# --- services ----------------------------------------------------------------
ensure_image "mastery-stack/php:$php_version" "$php_svc"
if ! docker run --rm --entrypoint php "mastery-stack/php:$php_version" -m 2>/dev/null | grep -qx ftp; then
  step "Rebuilding mastery-stack/php:$php_version with the PHP ftp extension..."
  "${DC[@]}" build "$php_svc"
fi
ensure_image "mastery-stack/opensearch:${OS_VERSION:-2.19.0}" opensearch

step "Starting nginx, $php_svc and $mysql_svc..."
./bin/mastery up nginx "$php_svc" "$mysql_svc" >/dev/null
step "Starting OpenSearch..."
"${DC[@]}" --profile opensearch up -d opensearch >/dev/null
wait_mysql
wait_opensearch
info "Services are ready (PHP $php_version, $mysql_svc, opensearch)"

# --- download Magento --------------------------------------------------------
step "Downloading Magento $version into data/$folder (this takes a few minutes)..."
# Magento 2.4.7/2.4.8 pins web-token/jwt-framework ^3.4, and every 3.4 release
# has a security advisory. Allow advisories for this install only.
"${DC[@]}" exec -T -u dev -w /var/www \
  -e COMPOSER_AUTH="$composer_auth" -e COMPOSER_MEMORY_LIMIT=-1 \
  -e COMPOSER_POLICY_ADVISORIES_BLOCK=0 \
  "$php_svc" composer create-project --no-interaction \
  --repository-url=https://repo.magento.com/ \
  "magento/project-community-edition=$version" "$folder"

( umask 077; printf '{\n  "http-basic": {\n    "repo.magento.com": {\n      "username": "%s",\n      "password": "%s"\n    }\n  }\n}\n' \
  "$MAGENTO_PUBLIC_KEY" "$MAGENTO_PRIVATE_KEY" > "data/$folder/auth.json" )
info "Wrote data/$folder/auth.json for later Composer commands (mode 600)"

# --- site, database ----------------------------------------------------------
step "Creating vhost http://$domain and database $db_name..."
./bin/mastery site add "$domain" magento "$php_version" "$folder"
./bin/mastery db create "$mysql_svc" "$db_name" >/dev/null

# --- Magento install ---------------------------------------------------------
step "Installing Magento (setup:install)..."
run_php php bin/magento setup:install \
  --base-url="http://$domain/" \
  --db-host="$mysql_svc" \
  --db-name="$db_name" \
  --db-user=root \
  --db-password="$MYSQL_ROOT_PASSWORD" \
  --admin-firstname=Admin \
  --admin-lastname=User \
  --admin-email="$admin_email" \
  --admin-user="$admin_user" \
  --admin-password="$admin_password" \
  --language=en_US \
  --currency=USD \
  --timezone=UTC \
  --backend-frontname=admin \
  --use-rewrites=1 \
  --search-engine=opensearch \
  --opensearch-host=opensearch \
  --opensearch-port=9200 \
  --opensearch-index-prefix="$index_prefix"

step "Setting store name: $store_name"
run_php php bin/magento config:set general/store_information/name "$store_name"

if [[ $demo -eq 1 ]]; then
  step "Installing Magento sample data..."
  "${DC[@]}" exec -T -u dev -w "/var/www/$folder" \
    -e COMPOSER_POLICY_ADVISORIES_BLOCK=0 \
    "$php_svc" php bin/magento sampledata:deploy --no-interaction
  run_php php bin/magento setup:upgrade --no-interaction
fi

step "Developer mode, reindex and cache flush..."
run_php php bin/magento deploy:mode:set developer
run_php php bin/magento indexer:reindex
run_php php bin/magento cache:flush

info "Magento $version is ready"
echo
echo "  Store URL:     http://$domain"
echo "  Admin URL:     http://$domain/admin"
echo "  Admin user:    $admin_user"
echo "  Admin pass:    $admin_password"
echo "  Admin email:   $admin_email"
echo "  Store name:    $store_name"
echo "  Sample data:   $([[ $demo -eq 1 ]] && echo installed || echo none)"
echo "  Folder:        data/$folder"
echo "  PHP:           $php_version ($php_svc)"
echo "  Database:      $mysql_svc / $db_name (user root)"
echo "  Search:        OpenSearch index prefix $index_prefix"
