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

exec "$@"
