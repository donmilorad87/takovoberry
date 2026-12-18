#!/usr/bin/env bash
# Tests for scripts/build-release.sh: the bundle holds exactly what production needs.
# Run: tests/ci/build-release.test.sh   (needs composer; builds from the committed HEAD)
set -euo pipefail
cd "$(dirname "$0")/../.."

out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
failures=0
check() { # check <description> <command…>
	local name="$1"; shift
	if "$@" > /dev/null 2>&1; then echo "  ✅ $name"; else echo "  ❌ $name"; failures=$((failures + 1)); fi
}

echo "build-release.sh"
RELEASE_DIR="$out/release" scripts/build-release.sh > "$out/build.log" 2>&1 || { cat "$out/build.log"; exit 1; }
plugin="$out/release/blueberry-rest-api"

check "plugin main file is in the bundle"            test -f "$plugin/blueberry-rest-api.php"
check "plugin source is in the bundle"               test -f "$plugin/src/Plugin.php"
check "production autoloader is installed"           test -f "$plugin/vendor/autoload.php"
check "runtime dependency (mpdf) is installed"       test -d "$plugin/vendor/mpdf/mpdf"
check "dev dependencies (phpunit) are left out"      test ! -e "$plugin/vendor/phpunit"
check "tests are left out"                           test ! -e "$plugin/tests"
check "phpunit.xml is left out"                      test ! -e "$plugin/phpunit.xml"
check "lint configs are left out"                   test ! -e "$plugin/phpcs.xml.dist" -a ! -e "$plugin/phpstan.neon.dist"
check "nothing outside the plugin is bundled"        test "$(ls "$out/release")" = blueberry-rest-api
check "bundle autoloader loads plugin classes"       php -r "require '$plugin/vendor/autoload.php'; exit(class_exists('Blueberry\\\\Support\\\\Jwt') ? 0 : 1);"

if (( failures > 0 )); then echo "$failures test(s) failed"; exit 1; fi
echo "All build-release tests passed"
