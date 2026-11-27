#!/usr/bin/env bash
# Tests that `npm version <patch|minor|major>` makes a deployable release: it bumps package.json AND the plugin's
# "Version:" header in ONE commit, tags it vX.Y.Z, and scripts/ci/check-release.sh accepts that tag.
# Runs in a throwaway git repository. Run: tests/ci/npm-version.test.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
plugin=backend/blueberry-rest-api/blueberry-rest-api.php
repo="$(mktemp -d)"
trap 'rm -rf "$repo"' EXIT
failures=0
check() { # check <description> <command…>
	local name="$1"; shift
	if "$@" > /dev/null 2>&1; then echo "  ✅ $name"; else echo "  ❌ $name"; failures=$((failures + 1)); fi
}
git_quiet() { git -C "$repo" -c user.name=t -c user.email=t@t "$@" > /dev/null 2>&1; }
header_version() { sed -nE 's/^[[:space:]*]*Version:[[:space:]]*([^[:space:]]+).*/\1/p' "$repo/$plugin"; }

echo "npm version"
mkdir -p "$repo/$(dirname "$plugin")" "$repo/scripts/ci"
cp "$root/package.json" "$repo/"
cp "$root/scripts/sync-plugin-version.mjs" "$repo/scripts/"
cp "$root/scripts/ci/check-release.sh" "$repo/scripts/ci/"
printf '<?php\n/**\n * Plugin Name: x\n * Version: 1.0.0\n */\n' > "$repo/$plugin"
(cd "$repo" && npm pkg set version=1.0.0)
git_quiet init -b master
git_quiet add -A
git_quiet commit -m init

log="$(cd "$repo" && GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t \
	npm version minor 2>&1)" || { echo "  ❌ npm version minor failed"; echo "$log"; exit 1; }

check "package.json is bumped to 1.1.0"                 test "$(node -p "require('$repo/package.json').version")" = 1.1.0
check "plugin Version: header is bumped to 1.1.0"       test "$(header_version)" = 1.1.0
check "tag v1.1.0 is created"                           git -C "$repo" rev-parse -q --verify refs/tags/v1.1.0
check "commit message is the version"                   test "$(git -C "$repo" log -1 --format=%s)" = 1.1.0
check "plugin header is part of the tagged commit"      sh -c "git -C '$repo' show v1.1.0:$plugin | grep -q 'Version: 1.1.0'"
check "nothing is left uncommitted"                     test -z "$(git -C "$repo" status --porcelain)"
check "the release check accepts the tag" \
	env -C "$repo" RELEASE_TAG=v1.1.0 MAIN_BRANCH_REF=master GITHUB_STEP_SUMMARY=/dev/null scripts/ci/check-release.sh

if (( failures > 0 )); then echo "$failures test(s) failed"; exit 1; fi
echo "All npm version tests passed"
