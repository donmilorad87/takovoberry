#!/bin/sh
set -e

WP_ROOT=/var/www/html
WP_CONFIG="$WP_ROOT/wp-config.php"

if [ ! -f "$WP_CONFIG" ]; then
  cp "$WP_ROOT/wp-config-sample.php" "$WP_CONFIG"

  sed -i "s/database_name_here/${WORDPRESS_DB_NAME:-blueberry}/" "$WP_CONFIG"
  sed -i "s/username_here/${WORDPRESS_DB_USER:-blueberry}/" "$WP_CONFIG"
  sed -i "s/password_here/${WORDPRESS_DB_PASSWORD:-blueberry}/" "$WP_CONFIG"
  sed -i "s/localhost/${WORDPRESS_DB_HOST:-db:3306}/" "$WP_CONFIG"

  if [ -n "$WORDPRESS_CONFIG_EXTRA" ]; then
    printf "\n%s\n" "$WORDPRESS_CONFIG_EXTRA" >> "$WP_CONFIG"
  fi
fi

# Pin home/site URL to $WP_HOME (read at runtime) so WP doesn't redirect to the URL stored in the DB.
# Runs on existing volumes too, since the block above only fires on first boot.
if ! grep -q "WP_HOME" "$WP_CONFIG"; then
  sed -i "/That's all, stop editing/i if (getenv('WP_HOME')) { define('WP_HOME', getenv('WP_HOME')); define('WP_SITEURL', getenv('WP_HOME')); }" "$WP_CONFIG"
fi

# Local stack: WordPress reports the "local" environment (the plugin then allows loopback image URLs).
if ! grep -q "WP_ENVIRONMENT_TYPE" "$WP_CONFIG"; then
  sed -i "/That's all, stop editing/i define('WP_ENVIRONMENT_TYPE', 'local');" "$WP_CONFIG"
fi

# Default administrator from WP_ADMIN_* (root .env). In the background: php-fpm must not wait for MySQL,
# which may still be booting, so the check is retried for up to a minute.
if [ -n "$WP_ADMIN_USER" ]; then
  (
    for attempt in $(seq 1 30); do
      case "$(php -d display_errors=0 /usr/local/bin/ensure-admin.php)" in
        *DEFAULT_ADMIN_DONE) exit 0 ;;
      esac
      sleep 2
    done
    echo "[default-admin] gave up: WordPress could not reach the database within 60s" >&2
  ) &
fi

exec "$@"
