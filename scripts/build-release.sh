#!/usr/bin/env bash
# Builds the production bundle of the Blueberry REST API plugin into $RELEASE_DIR/blueberry-rest-api:
# the plugin's files known to git (never vendor/, .env or other ignored files), minus tests,
# plus `composer install --no-dev` from the committed composer.lock — the exact dependencies the tests ran with.
# Env: RELEASE_DIR (default: release)
set -euo pipefail
cd "$(dirname "$0")/.."

plugin_src=backend/blueberry-rest-api
release_dir="${RELEASE_DIR:-release}"
target="$release_dir/blueberry-rest-api"

[[ -f "$plugin_src/composer.lock" ]] || { echo "$plugin_src/composer.lock is missing: run composer install there and commit it" >&2; exit 1; }

rm -rf "$release_dir"
mkdir -p "$target"

# Tracked + new-but-not-ignored files, so a local build matches what CI builds from a checkout.
git -C "$plugin_src" ls-files --cached --others --exclude-standard -z \
	| grep -zv -e '^tests/' -e '^phpunit\.xml' -e '^phpcs\.xml' -e '^phpstan\.neon' \
	| rsync -a --from0 --files-from=- "$plugin_src/" "$target/"

composer install --working-dir="$target" --no-dev --optimize-autoloader --classmap-authoritative \
	--no-interaction --no-progress

echo "Bundle: $target ($(find "$target" -type f | wc -l) files, $(du -sh "$target" | cut -f1))"
