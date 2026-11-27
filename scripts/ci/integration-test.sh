#!/usr/bin/env bash
# Integration test on a throwaway copy of the local Docker stack (MySQL + WordPress PHP-FPM + nginx):
#   1. starts db, wordpress, nginx under their own compose project (own volumes; local data is never touched)
#   2. installs WordPress with WP-CLI and activates the Blueberry plugin
#   3. runs backend/blueberry-rest-api/tests/integration/wordpress_container_test.sh over HTTPS
#      (login → todo → plantation → visit → timeline → deletes)
# Needs: docker, python3, and the plugin's vendor/ (composer install) — the plugin folder is mounted from the repo.
# Env: COMPOSE_PROJECT_NAME (default takovoberry-ci), KEEP_STACK=1 to leave it running for debugging.
set -euo pipefail
cd "$(dirname "$0")/../.."

export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-takovoberry-ci}"
base="https://localhost:9443"
admin_user=ci-admin
admin_pass="ci-$(date +%s)-pass"

[[ -f backend/blueberry-rest-api/vendor/autoload.php ]] \
	|| { echo "Run composer install in backend/blueberry-rest-api first" >&2; exit 1; }

# docker compose reads .env; CI has none, so build one from the example with the URL this stack answers on.
if [[ ! -f .env ]]; then
	sed "s|^WP_HOME=.*|WP_HOME=$base|" .env.example > .env
	created_env=yes
fi

cleanup() {
	local status=$?
	if (( status != 0 )); then
		echo "── WordPress / nginx logs ──"
		docker compose logs --tail 60 wordpress nginx || true
	fi
	[[ "${KEEP_STACK:-}" == 1 ]] || docker compose down -v --remove-orphans > /dev/null 2>&1 || true
	[[ "${created_env:-}" == yes ]] && rm -f .env
	return "$status"
}
trap cleanup EXIT

echo "▶ Starting db, wordpress, nginx ($COMPOSE_PROJECT_NAME)"
docker compose up -d --build db wordpress nginx

echo "▶ Waiting for MySQL"
# TCP ping: MySQL's first-boot temporary server has networking off, so this only succeeds on the real server.
for attempt in $(seq 1 60); do
	docker compose exec -T db sh -c 'mysqladmin ping -h 127.0.0.1 -uroot -p"$MYSQL_ROOT_PASSWORD" --silent' 2> /dev/null && break
	(( attempt == 60 )) && { echo "MySQL did not come up in 120s" >&2; exit 1; }
	sleep 2
done

echo "▶ Installing WordPress + activating the plugin (WP-CLI)"
docker compose exec -T wordpress curl -fsSLo /tmp/wp-cli.phar https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
wp() { docker compose exec -T wordpress php -d error_reporting=0 /tmp/wp-cli.phar --allow-root --path=/var/www/html "$@"; }
wp core install --url="$base" --title="TakovoBerry CI" --admin_user="$admin_user" \
	--admin_password="$admin_pass" --admin_email=ci@example.com --skip-email
wp plugin activate blueberry-rest-api
wp rewrite structure '/%postname%/'

echo "▶ Running the REST integration test"
# The stack's self-signed cert is its own CA (docker/nginx/certs), so curl can verify it instead of using -k.
CURL_CA_BUNDLE="$PWD/docker/nginx/certs/localhost.crt" \
BASE_URL="$base/wp-json/blueberry/v1" WP_USER="$admin_user" WP_PASS="$admin_pass" \
	backend/blueberry-rest-api/tests/integration/wordpress_container_test.sh
