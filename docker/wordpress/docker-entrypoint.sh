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

exec "$@"
