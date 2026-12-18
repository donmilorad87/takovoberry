# TakovoBerry

Plantation management for blueberry growers: a **headless WordPress** backend (the custom **Blueberry REST API** plugin) and a **Flutter** app that talks to it.

| | URL |
|---|---|
| **Production** | https://takovoberry.blazingsun.space (API: `/wp-json/blueberry/v1`, admin: `/wp-admin/`) |
| **Local** (through the shared reverse proxy) | https://local.takovoberry.com |
| Local (direct, no proxy) | https://localhost:9443 · phpMyAdmin https://local.takovoberry.com/phpmyadmin/ |

Production runs on Hostinger shared hosting (PHP 8.5, MariaDB 11.8) and is deployed by **GitHub Actions over SSH** whenever you push a release tag.

## Contents

1. [Repository layout](#1-repository-layout)
2. [Local development](#2-local-development)
3. [Testing](#3-testing)
4. [How production fits together](#4-how-production-fits-together)
5. [The CI/CD pipeline](#5-the-cicd-pipeline)
6. [Deploying from zero (first deployment)](#6-deploying-from-zero-first-deployment)
7. [Everyday workflow](#7-everyday-workflow)
8. [Releasing a new version (a new deploy)](#8-releasing-a-new-version-a-new-deploy)
9. [Database: WordPress and the plugin tables](#9-database-wordpress-and-the-plugin-tables)
10. [Maintenance mode and downtime](#10-maintenance-mode-and-downtime)
11. [The production `wp-config.php` and DB credentials](#11-the-production-wp-configphp-and-db-credentials)
12. [Backups and restore](#12-backups-and-restore)
13. [Rolling back a bad release](#13-rolling-back-a-bad-release)
14. [Logs and debugging](#14-logs-and-debugging)
15. [Troubleshooting](#15-troubleshooting)
16. [Reference](#16-reference)

All server commands below use this login (set up in [step 6.1](#61-ssh-deploy-key)):

```bash
ssh -p 65002 -i ~/.ssh/takovoberry_deploy u383076216@46.202.158.29
cd domains/blazingsun.space/public_html/takovoberry      # the WordPress folder on the server
```

---

## 1. Repository layout

```
backend/blueberry-rest-api/     the WordPress plugin — the whole backend (REST controllers, models, schema, admin pages)
  ├── blueberry-rest-api.php    plugin entry point; its "Version:" header is kept equal to package.json
  ├── src/                      Admin/, Database/Schema.php, Models/, Rest/, Support/
  ├── tests/                    PHPUnit unit tests + tests/integration/wordpress_container_test.sh
  └── composer.json / .lock     PHP dependencies — composer.lock IS committed (CI and deploys install exactly it); vendor/ never is
frontend/                       Flutter app
e2e/                            Playwright tests for the Flutter web build (run by hand, see 3.5)
docker/ + docker-compose.yml    local stack: MySQL, WordPress (PHP-FPM 8.5), nginx, phpMyAdmin, Flutter toolchain
package.json                    the release version (`npm version patch|minor|major`); no dependencies
.github/workflows/ci-cd.yml     the CI/CD pipeline
scripts/build-release.sh        builds the deployable plugin bundle
scripts/deploy.sh               deploys WordPress + the plugin over SSH
scripts/ci/                     check-release.sh, integration-test.sh, summary.sh
tests/ci/                       tests of the release rules and the bundle
deploy/known_hosts              pinned SSH host keys of the production server
docs/, documentation/           API, testing, UI and user documentation
```

---

## 2. Local development

### 2.1 Start the stack

```bash
cp .env.example .env                                   # first time only
(cd backend/blueberry-rest-api && composer install)    # plugin dependencies (mounted into the container)
docker compose up -d db wordpress nginx phpmyadmin
```

| Service | Container | Port on your machine |
|---|---|---|
| MySQL (`mysql:latest`) | `blueberry_db` | `127.0.0.9:3307` |
| WordPress, PHP-FPM 8.5 | `blueberry_wordpress` | — (behind nginx) |
| nginx (HTTPS, self-signed) | `blueberry_nginx` | `9443` (HTTPS), `9080` (redirects to HTTPS) |
| phpMyAdmin | `blueberry_phpmyadmin` | `9081`, and `/phpmyadmin/` through nginx |
| Flutter toolchain | `blueberry_flutter` | — (`docker compose exec flutter flutter …`) |

The MySQL port is bound to its own loopback address `127.0.0.9` so it never collides with the other projects' databases (blazingsun uses `127.0.0.1:3307`).

### 2.2 `.env`

| Key | Local value | Meaning |
|---|---|---|
| `MYSQL_DATABASE` / `MYSQL_USER` / `MYSQL_PASSWORD` / `MYSQL_ROOT_PASSWORD` | `blueberry` / `blueberry` / `blueberry` / `root` | local database only — production uses its own credentials from GitHub secrets ([section 11](#11-the-production-wp-configphp-and-db-credentials)) |
| `WP_HOME` | `https://local.takovoberry.com` | the URL WordPress builds links with; pinned into `wp-config.php` by the container entrypoint |
| `PMA_ABSOLUTE_URI` | `https://local.takovoberry.com/phpmyadmin/` | phpMyAdmin's public URL |
| `WP_ADMIN_USER` / `WP_ADMIN_PASSWORD` / `WP_ADMIN_EMAIL` | empty in `.env.example` | default WordPress administrator: every time the `wordpress` container starts, the entrypoint creates this user if it does not exist (an existing user is never changed; WordPress must already be installed). Leave empty to turn it off. Write a literal `$` in the password as `$$` |

### 2.3 https://local.takovoberry.com (shared reverse proxy)

Several Docker projects run on this machine at once, so a shared reverse proxy (`~/Desktop/reverse-proxy`, container `rgbc-reverse-proxy`) listens on `192.168.0.109:443` and routes each hostname to its project. For takovoberry:

- `reverse-proxy/nginx.conf` has a `server_name local.takovoberry.com` block that forwards to `https://127.0.0.1:9443` (this project's nginx).
- TLS uses an mkcert certificate: `reverse-proxy/certs/takovoberry.pem` + `takovoberry-key.pem` (valid until Feb 2029). Renew with
  `cd ~/Desktop/reverse-proxy/certs && mkcert -cert-file takovoberry.pem -key-file takovoberry-key.pem local.takovoberry.com`.
- **Hosts file** on every machine that should open it (Windows: `C:\Windows\System32\drivers\etc\hosts`, Linux: `/etc/hosts`):
  ```
  192.168.0.109 local.takovoberry.com
  ```
- Windows must trust the mkcert root CA (already the case if slotm.local / local.talkila.com open without a warning).
- After editing `reverse-proxy/nginx.conf`, **restart** the proxy (`docker restart rgbc-reverse-proxy`): the config is a single-file bind mount, and editors that replace the file leave a plain `nginx -s reload` reading the old copy.

### 2.4 WordPress admin and WP-CLI locally

Admin: https://local.takovoberry.com/wp-admin/. WP-CLI is not baked into the image; run it on demand:

```bash
docker exec blueberry_wordpress curl -sSLo /tmp/wp-cli.phar https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
docker exec blueberry_wordpress php /tmp/wp-cli.phar --allow-root --path=/var/www/html user list
docker exec blueberry_wordpress php /tmp/wp-cli.phar --allow-root --path=/var/www/html user update <login> --user_pass='<new>' --skip-email
```

WordPress core lives in the `wp_data` volume, so rebuilding the image does **not** update it — use `… core update` and `… core update-db` as above.

### 2.5 Upgrading MySQL locally

`mysql:latest` jumps major versions on `docker compose pull`. MySQL only upgrades from the previous LTS, so a big jump fails with `Cannot upgrade from X to Y`. Fix: back up (`docker exec blueberry_db sh -c 'mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --databases "$MYSQL_DATABASE"' > backup.sql`), start once on the intermediate LTS (`image: mysql:lts`), then go back to `mysql:latest`.

### 2.6 Flutter app

#### Install Flutter (once per machine)

Install the Flutter SDK (stable channel, Dart ≥ 3.10.7) using the [official guide](https://docs.flutter.dev/get-started/install) and put `flutter/bin` on your `PATH`. Then run `flutter doctor` and fix whatever it reports for the platform you want to build for:

| Run the app as | OS | Extra requirements |
|---|---|---|
| Linux desktop | Linux | `sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev libstdc++-12-dev` (Debian/Ubuntu) |
| Windows desktop | Windows | Visual Studio 2022 with the **Desktop development with C++** workload (Visual Studio, not VS Code) |
| macOS desktop / iOS | macOS | Xcode plus `sudo xcodebuild -runFirstLaunch`; CocoaPods (`brew install cocoapods`) |
| Android | any | Android Studio (SDK, platform tools, an emulator) and `flutter doctor --android-licenses` |
| Web | any | Chrome |

#### Choose the server (in the app)

On first launch the app opens a **Choose server** screen. Enter the site root, for example `https://takovoberry.blazingsun.space` (if you leave out `https://`, it is added for you). The app adds `/wp-json/blueberry/v1` itself. The choice is saved on the device. After that the login screen shows **Server: …** with an **Edit** button for changing it.

The address has to be reachable **from the device running the app**:
- Desktop or web on the machine running Docker: `https://local.takovoberry.com` (needs the hosts entry from 2.3) or `https://localhost:9443`.
- Android emulator: `https://10.0.2.2:9443` (the emulator's alias for the host).
- Phone on your network: the host's LAN IP, for example `https://192.168.0.109:9443`.

#### `frontend/.env` (required: the build fails without it)

The file is gitignored but listed as an asset in `pubspec.yaml`, so a fresh clone has to create it. An empty file works:

```bash
# frontend/.env
base_url=https://local.takovoberry.com   # optional: pre-fills the Choose server screen
allow_insecure_certs=true            # only if this device does not trust the mkcert CA (has no effect on web)
```

#### Run it (the same commands on Linux, Windows and macOS)

```bash
cd frontend
flutter pub get
flutter devices                # list the available targets
flutter run -d linux           # or: -d windows | -d macos | -d chrome | -d <emulator/phone id>
```

While the app is running: `r` hot reloads, `R` hot restarts, `q` quits.

Release builds: `flutter build linux|windows|macos|web|apk|ios`. The output goes to `frontend/build/`, for example `build/linux/x64/release/bundle/workspace`.

#### Without a local Flutter install (Docker)

The `blueberry_flutter` container includes the SDK. Use it for `pub get`, tests and web builds. It cannot open desktop windows or use attached devices.

```bash
docker compose exec flutter flutter pub get
docker compose exec flutter flutter test
docker compose exec flutter flutter build web
```

---

## 3. Testing

### 3.1 PHPUnit (plugin unit tests)

```bash
cd backend/blueberry-rest-api
composer install
vendor/bin/phpunit
```

### 3.2 WordPress integration test (same as CI)

Starts a **separate, throwaway** copy of the Docker stack (compose project `takovoberry-ci`, its own volumes), installs WordPress with WP-CLI, activates the plugin, then runs `tests/integration/wordpress_container_test.sh` (login → todo → plantation → visit → timeline → deletes) over HTTPS:

```bash
docker compose down            # the stack uses fixed container names and ports; your data volumes are kept
scripts/ci/integration-test.sh # KEEP_STACK=1 leaves the test stack running for debugging
docker compose up -d db wordpress nginx phpmyadmin
```

Against your running local stack instead: `CURL_CA_BUNDLE=docker/nginx/certs/localhost.crt BASE_URL=https://localhost:9443/wp-json/blueberry/v1 WP_USER=<login> WP_PASS=<password> backend/blueberry-rest-api/tests/integration/wordpress_container_test.sh`.

### 3.3 Test groups (one feature at a time)

`tests/groups.json` splits the PHPUnit and Playwright tests by feature: `auth`, `ownership`, `settings`, `timeline`.
`scripts/test-groups.mjs` runs them (no dependencies):

```bash
npm run test:groups -- --list                 # groups and file counts
npm run test:groups -- --check                # fails if a test file is in no group (CI runs it)
npm run test:groups -- timeline               # that group, PHPUnit + Playwright
npm run test:groups -- timeline --kind=e2e    # only its Playwright specs (Flutter web build on localhost:8085)
```

In CI, a push or PR picks its PHPUnit groups with a flag: `[test: auth]` or `[test: auth,timeline]` in the head commit
message (push) or the PR title (PR); `[test: all]` or no flag runs all, and an unknown name fails the run with the list
of valid names. Release tags always run everything. A manual run (Actions → CI/CD → Run workflow) takes `test_groups`
(`all` or e.g. `auth,timeline`) instead. The 🧭 Test groups job (`scripts/ci/pick-groups.mjs`) decides and shows the
groups and why in the run summary. The WordPress integration test always runs.

### 3.4 Pipeline script tests

```bash
tests/ci/check-release.test.sh   # the release rules (section 8)
tests/ci/npm-version.test.sh     # npm version bumps package.json + plugin header and makes an accepted tag
tests/ci/build-release.test.sh   # the deploy bundle holds exactly what production needs
```

### 3.4b Lint (coding standard)

The plugin follows the WordPress Coding Standards (`backend/blueberry-rest-api/phpcs.xml.dist`, tabs, see `.editorconfig`)
and PHPStan level 3 with the WordPress stubs (`phpstan.neon.dist`). Both are composer dev dependencies of the plugin:

```bash
npm run lint          # PHPStan (must be 0 errors), then PHPCS
npm run lint:fix      # phpcbf: auto-fixes PHPCS formatting
```

CI runs them in the 🧹 Lint job: PHPStan fails the run, PHPCS is report-only until the remaining hand-fix findings are gone.

### 3.5 Flutter

`cd frontend && flutter test` for unit/widget tests. The Playwright tests in `e2e/` drive the Flutter **web** build and are run by hand (`docs/testing.md`); they are not part of the pipeline.

---

## 4. How production fits together

```
Your machine                      GitHub                                          Hostinger
─────────────                     ──────                                          ─────────
git push master    ──────────▶    tests: PHP checks + unit, WP integration   (never deploys)
git push tag v1.2.3 ─────────▶    tests ─▶ release check ─▶ bundle ─▶ deploy ──SSH──▶ domains/blazingsun.space/
                                                                                       public_html/takovoberry/
```

On the server, `public_html/takovoberry/` is a normal WordPress install and the subdomain's document root:

```
public_html/takovoberry/
├── wp-config.php          ← created by the first deploy (DB credentials from GitHub secrets, fresh salts), chmod 600
├── .htaccess, wp-cli.yml  ← pretty permalinks (needed for /wp-json/)
├── wp-admin/ wp-includes/ ← WordPress core: installed by the first deploy, updated to the latest release on every deploy
└── wp-content/
    ├── plugins/blueberry-rest-api/   ← THE ONLY folder the deploy overwrites (rsync --delete)
    ├── plugins/<others>, themes/     ← never touched by deploys
    └── uploads/                      ← never touched by deploys
```

`public_html/` also holds the separate **blazingsun.space** site and **talkila**. TakovoBerry's deploy only ever writes inside `public_html/takovoberry/`.

---

## 5. The CI/CD pipeline

Workflow file: `.github/workflows/ci-cd.yml`.

### When it runs

**Tests run on every change. The site is deployed only when you push a release tag.**

| Event | Name in the Actions list | Tests | Deploys |
|---|---|---|---|
| **Pull request into `master`**: opened, new commits, reopened, or draft marked "Ready for review" | `🔎 PR #12: <PR title>` | ✅ | ❌ |
| **PR merged into `master`** (merge, squash or rebase) | `✅ master: <commit message>` | ✅ | ❌ |
| **Direct push to `master`** | `✅ master: <commit message>` | ✅ | ❌ |
| **Release tag pushed**: `vX.Y.Z` | `🚀 Release v1.2.0` | ✅ | ✅ only if every test **and** the release check pass |
| **Manual** (Actions → CI/CD → Run workflow) on a **branch** | `🔁 Manual checks on master by <you>` | ✅ | ❌ |
| **Manual** on a **tag** (choose the tag under "Use workflow from") | `🚀 Release v1.2.0` | ✅ | ✅ redeploys that release |

A merged pull request *is* a push to `master`, so "push to master" covers both.

### Jobs

```
🐘 PHP checks + unit tests ──┐
🔗 WordPress integration ────┼──→ 📦 Release bundle ──→ 🚀 Deploy to takovoberry.blazingsun.space
🏷️ Release check (tags) ─────┘     (tags only)            (tags only, everything green)
```

| Job | Runs on | Steps | Shown in the run summary |
|---|---|---|---|
| 🐘 **PHP checks + unit tests** | everything | `composer validate`, `composer install`, `php -l` on every plugin file, **PHPUnit**, tests of the release rules, of `npm version` and of the bundle builder | ✅/❌ per step, with output |
| 🔗 **WordPress integration** | everything | Validates `docker-compose.yml`, starts the real stack (MySQL, WordPress PHP-FPM 8.5, nginx), installs WordPress, activates the plugin, runs the REST test over HTTPS | ✅/❌ with output |
| 🏷️ **Release check** | tags only | `scripts/ci/check-release.sh`: tag is `vX.Y.Z`, equals `package.json` and the plugin's `Version:` header, is higher than every earlier release, and its commit is on `master` | Release notes (commits since the previous tag), or why the tag was rejected |
| 📦 **Release bundle** | tags only | `scripts/build-release.sh`: the plugin's git-tracked files (no tests) + `composer install --no-dev` from the committed `composer.lock` | File count and size |
| 🚀 **Deploy** | tags only | See [What the deploy does](#what-the-deploy-does) | WordPress version, files sent/deleted, smoke-test result |

Outdated PR runs are cancelled. Deploys never overlap and appear under **Environments → production**.

To allow merging only green PRs: **Settings → Branches → Add rule for `master`** → require the checks *PHP checks + unit tests* and *WordPress integration*.

---

## 6. Deploying from zero (first deployment)

Everything needed to bring TakovoBerry up on the empty `public_html/takovoberry` folder. Already in place: the subdomain **takovoberry.blazingsun.space** (document root `public_html/takovoberry`, HTTPS working) and the database **`u383076216_takovoberry`** (user `u383076216_takovoberry`, host `localhost`).

### 6.1 SSH deploy key

GitHub logs in with a key of its own, never with the hosting password.

```bash
ssh-keygen -t ed25519 -f ~/.ssh/takovoberry_deploy -C "github-actions-deploy-takovoberry" -N ""
cat ~/.ssh/takovoberry_deploy.pub
```

Add the printed line in **hPanel → Websites → blazingsun.space → Advanced → SSH Access → SSH keys** (or append it to `~/.ssh/authorized_keys` on the server). Test, which must print `ok` without a password prompt:

```bash
ssh -i ~/.ssh/takovoberry_deploy -p 65002 u383076216@46.202.158.29 'echo ok'
```

### 6.2 GitHub variables and secrets

**github.com/donmilorad87/takovoberry → Settings → Secrets and variables → Actions**

Variables (tab **Variables**, visible in logs — nothing secret here). Use **Actions** → Variables/Secrets: values saved under **Agents**, **Codespaces** or **Dependabot** are invisible to this workflow, and the deploy stops with `SSH_HOST: missing`.

| Name | Value |
|---|---|
| `SSH_HOST` | `46.202.158.29` |
| `SSH_PORT` | `65002` |
| `SSH_USER` | `u383076216` |
| `DEPLOY_PATH` | `domains/blazingsun.space/public_html/takovoberry` |
| `DB_NAME` | `u383076216_takovoberry` |
| `DB_USER` | `u383076216_takovoberry` |
| `DB_HOST` | `localhost` |

Secrets (tab **Secrets**, masked in logs):

| Name | Value |
|---|---|
| `SSH_PRIVATE_KEY` | the whole output of `cat ~/.ssh/takovoberry_deploy`, including the `-----BEGIN` / `-----END` lines |
| `DB_PASSWORD` | the database password from hPanel → Databases |
| `WP_ADMIN_USER` | login of the first WordPress administrator (e.g. `miler`) |
| `WP_ADMIN_PASSWORD` | a strong password for it, e.g. from `openssl rand -base64 24` |
| `WP_ADMIN_EMAIL` | that administrator's e-mail |

The three `WP_ADMIN_*` secrets are used **only by the first deploy** (WordPress install). Afterwards you can delete them; change the admin password in wp-admin, not in GitHub.

The server's SSH host keys are pinned in `deploy/known_hosts`: the deploy refuses to connect to anything else.

### 6.3 Production environment (optional approval gate)

**Settings → Environments → production** is created by the first deploy. Add **Required reviewers** there if you want to click "Approve" before every deploy.

### 6.4 First release

```bash
git push origin master                 # the pipeline files must be on master; wait for the green ✅ run
npm version major && git push origin master --follow-tags   # 0.1.0 → 1.0.0 (section 8)
```

The first deploy sees an empty folder and:
1. removes Hostinger's `default.php` placeholder and downloads the latest WordPress,
2. tests the DB credentials, then creates `wp-config.php` with them and fresh salts (`DISALLOW_FILE_EDIT`, `WP_ENVIRONMENT_TYPE=production`), `chmod 600`,
3. runs `wp core install` with the `WP_ADMIN_*` secrets and turns on pretty permalinks (`.htaccess`),
4. uploads and activates the plugin, creates its tables, and runs the smoke test.

No maintenance window is needed: there is no live site yet.

### 6.5 Right after the first deploy

1. Log in at https://takovoberry.blazingsun.space/wp-admin/ with the `WP_ADMIN_*` user.
2. **Blueberry → Configurations**: set the **JWT secret** (otherwise tokens are signed with the WordPress salts, which also works) and the **SMTP** settings for e-mailed reports.
3. Create the farmer/agronomist users the app will log in with.
4. Point the Flutter production build at `base_url=https://takovoberry.blazingsun.space`.
5. Optional: **Settings → Reading → Discourage search engines** — the site is an API, not a public website.

---

## 7. Everyday workflow

```
feature branch ──PR──▶ master ──(tests)──▶ … more merges … ──bump version + tag──▶ production
```

1. Work on a branch; run the stack and the tests locally ([sections 2–3](#2-local-development)).
2. Open a pull request into `master`. The tests run on every push to the PR.
3. Merge when green. `master` collects tested changes; **nothing is deployed** yet.
4. When you want those changes live, release ([section 8](#8-releasing-a-new-version-a-new-deploy)).

```bash
git checkout -b feature/new-report
# …edit, commit…
git push -u origin feature/new-report     # then open a PR into master on GitHub
```

---

## 8. Releasing a new version (a new deploy)

The release version lives in **`package.json`** (`"version"`) and is copied into the plugin's **`Version:` header** (`backend/blueberry-rest-api/blueberry-rest-api.php`) so WordPress shows it too. A tag deploys only if:

| Rule | Example of a rejected tag |
|---|---|
| The tag must look like `vX.Y.Z` | `v1.0`, `1.0.0`, `v1.0.0-beta` |
| It must equal the `package.json` version at that commit, so the version was bumped | `v1.1.0` while `package.json` still says `1.0.0` |
| The plugin's `Version:` header must say the same | `package.json` bumped by hand, header forgotten |
| It must be higher than every earlier release | `v1.0.4` after `v1.0.5` exists |
| Its commit must already be on `master` | a tag on a feature branch |

### Recommended: one command bumps and tags

Start on an up-to-date `master` with all your changes merged:

```bash
git checkout master && git pull

npm version patch          # 1.0.0 → 1.0.1  bug fixes
npm version minor          # 1.0.1 → 1.1.0  new features
npm version major          # 1.1.0 → 2.0.0  big/breaking API changes the Flutter app must follow
# npm version edits package.json, copies the number into the plugin header (scripts/sync-plugin-version.mjs),
# commits both as "1.1.0" and creates the tag v1.1.0

git push origin master --follow-tags     # pushes the bump commit AND the tag
```

No `npm install` is needed: `package.json` has no dependencies, only the `version` hook. `npm version` refuses to run with uncommitted changes — commit or stash them first.

This starts two runs: `✅ master: 1.1.0` (tests only) and `🚀 Release v1.1.0` (tests, release check, bundle, deploy).

### Manual alternative

Same result, step by step:

```bash
v=1.1.0
npm pkg set version=$v && node scripts/sync-plugin-version.mjs   # or edit both files by hand
git commit -am "$v"
git tag "v$v"
git push origin master "v$v"
```

### First release

`package.json` starts at `0.1.0`. For the first production deploy run `npm version major` (→ `1.0.0`) or `npm version patch` (→ `0.1.1`), then `git push origin master --follow-tags`.

Then watch **Actions → 🚀 Release v1.1.0**. The run summary shows the release notes, the bundle size, the files sent and the smoke-test result.

### What the deploy does

`scripts/deploy.sh`, over SSH:

| # | Step | Detail |
|---|---|---|
| 1 | Check the server | WP-CLI must exist; WordPress core is downloaded if the folder has none (first deploy) |
| 2 | **DB credentials** | Tested with a real connection **before** anything is written. Then `wp-config.php` is created (first deploy) or its `DB_NAME/DB_USER/DB_PASSWORD/DB_HOST` are re-synced from GitHub (salts never change) |
| 3 | Installed? | `wp core is-installed` — only asked after step 2 proved the credentials, so a bad password can never trigger a reinstall |
| 4 | **Maintenance on** | `wp maintenance-mode activate`: visitors and the app get HTTP 503 "Briefly unavailable for scheduled maintenance" |
| 5 | WordPress core | `wp core update` to the latest WordPress release (first deploy: `wp core install` instead) |
| 6 | **Upload only what changed** | `rsync --checksum --delete` of `wp-content/plugins/blueberry-rest-api/` only: new/changed files are sent, files removed from the plugin are deleted. Uploads, themes and other plugins are never touched |
| 7 | Plugin + database | `wp plugin activate`, `Schema::create_tables()` (dbDelta: adds new tables/columns), `wp core update-db` |
| 8 | **Maintenance off** | `wp maintenance-mode deactivate` |
| 9 | Smoke test | `/wp-json/blueberry/v1` must answer with the `blueberry/v1` namespace, a login with bad credentials must get **401**, and `/wp-config.php` must not show its source |

A typical release (code change, same WordPress version) is in maintenance for a few seconds.

### Deploy without the tests (deploy-only flag)

For a release whose code is already tested (a text change, a hotfix that cannot wait), the pipeline can skip every
test job and only check the tag, build and deploy. Two ways to set the flag:

```bash
# 1. In the release commit's message: the tag's run sees it
npm version patch -m "%s [deploy-only]"
git push origin master --follow-tags

# 2. Redeploying an existing tag by hand (or tick "Deploy only" in Actions → CI/CD → Run workflow)
gh workflow run ci-cd.yml --ref v1.1.0 -f deploy_only=true
```

The release check (🏷️) still runs, and a failed build still stops the deploy. Nothing tests that release: use the
flag only for changes the tests already passed on.

The Flutter app is not part of this pipeline (it is built by hand, see 2.6): a release here is always web code only
(WordPress and the plugin), so there is no separate flag for the apps.

### Redeploy a release

Actions → CI/CD → **Run workflow** → "Use workflow from" → pick the **tag** (e.g. `v1.1.0`) → Run. Only the latest release can be redeployed (rule 3).

### Useful tag commands

```bash
git tag --list 'v*' --sort=-v:refname | head   # releases, newest first
git push origin :refs/tags/v1.1.0               # delete a tag on GitHub (e.g. it was rejected), then:
git tag -d v1.1.0                               # …delete it locally, fix, tag again
```

---

## 9. Database: WordPress and the plugin tables

- **Plugin tables** (`wp_blueberry_*`) are defined in `backend/blueberry-rest-api/src/Database/Schema.php` and applied with WordPress's `dbDelta()`, which **creates missing tables and adds missing columns/indexes** but never drops or renames anything. Every deploy runs it, so a new column in `Schema.php` reaches production with the next release.
- **Removing or renaming** a column needs SQL by hand (and a backup first, [section 12](#12-backups-and-restore)), with the `sql` helper below: `sql -e "ALTER TABLE wp_blueberry_… DROP COLUMN …"`.
- **dbDelta's format is strict**: one column per line, two spaces between `PRIMARY KEY` and its column, `KEY` not `INDEX`. A wrongly formatted line is silently skipped — check after a release with `sql -e "DESCRIBE wp_blueberry_<table>"`.
- **WordPress's own tables** are upgraded by `wp core update-db` on every deploy (after `wp core update`).

**SQL on the server.** Hostinger disables PHP's `proc_open()`, so the WP-CLI commands that launch the MySQL client — `wp db query`, `wp db export`, `wp db import`, `wp db cli` — fail with *"Cannot do 'Process::run'"*. Call `mysql` / `mysqldump` directly instead, with the credentials read from `wp-config.php`. In an SSH session in the WordPress folder:

```bash
sql() { MYSQL_PWD="$(wp config get DB_PASSWORD)" mysql -u "$(wp config get DB_USER)" "$(wp config get DB_NAME)" "$@"; }
sql -e "SHOW TABLES"                       # then any query: sql -e "SELECT …"
```
- Plugin settings (JWT secret, SMTP, …) live in the database, set in **Blueberry → Configurations**, never in git.

---

## 10. Maintenance mode and downtime

### During a deploy
Maintenance is on only for steps 5–7 (core update, rsync, DB upgrade): usually a few seconds. The API returns **503**; the Flutter app should show a retry.

### If a deploy fails
- **Before** maintenance (bad DB credentials, SSH, missing secrets): nothing changed on the live site.
- **After** maintenance went on: the site **stays in maintenance** rather than running half-deployed code. The run shows `Deploy failed — site left in maintenance mode`. Fix the cause and redeploy the tag, or lift it by hand. WordPress itself ignores a maintenance flag older than **10 minutes**, so the site cannot be stuck forever.

### By hand
```bash
wp maintenance-mode status
wp maintenance-mode activate      # before risky manual work
wp maintenance-mode deactivate
```

---

## 11. The production `wp-config.php` and DB credentials

Local and production databases have **different credentials**: local ones come from `.env` (`blueberry`/`blueberry`); production's come from GitHub (`DB_NAME`, `DB_USER`, `DB_HOST` variables + the `DB_PASSWORD` secret) and are written into `wp-config.php` on the server by the deploy. The production password is **never** stored in git, `.env` or this README.

### Changing the database password

1. Put the new password in GitHub → **Secrets → `DB_PASSWORD`**.
2. Change it in **hPanel → Databases → `u383076216_takovoberry` → Change password** — from now on the site shows "Error establishing a database connection" until step 3.
3. Immediately redeploy the latest tag (Actions → Run workflow → tag). The deploy tests the new password, writes it into `wp-config.php`, and the site is back.

If the secret has a typo, the deploy stops at step 2 **without** touching `wp-config.php`.

### Other `wp-config.php` settings

Created once by the first deploy. Change a value with WP-CLI on the server, e.g. `wp config set WP_DEBUG true --raw`; deploys only ever rewrite the four `DB_*` values. Never copy `wp-config.php` into the repository.

---

## 12. Backups and restore

Hostinger keeps automatic daily backups (hPanel → Files → Backups). Take your own before risky releases or manual SQL:

```bash
# database → a file on your machine
ssh -p 65002 -i ~/.ssh/takovoberry_deploy u383076216@46.202.158.29 \
  'cd domains/blazingsun.space/public_html/takovoberry && MYSQL_PWD="$(wp config get DB_PASSWORD)" mysqldump --single-transaction -u "$(wp config get DB_USER)" "$(wp config get DB_NAME)"' > takovoberry-$(date +%F).sql

# uploads → a file on your machine
ssh -p 65002 -i ~/.ssh/takovoberry_deploy u383076216@46.202.158.29 \
  'cd domains/blazingsun.space/public_html/takovoberry && tar -cz wp-content/uploads' > takovoberry-uploads-$(date +%F).tar.gz
```

Restore the database:

```bash
ssh -p 65002 -i ~/.ssh/takovoberry_deploy u383076216@46.202.158.29 \
  'cd domains/blazingsun.space/public_html/takovoberry && wp maintenance-mode activate && MYSQL_PWD="$(wp config get DB_PASSWORD)" mysql -u "$(wp config get DB_USER)" "$(wp config get DB_NAME)" && wp maintenance-mode deactivate' < takovoberry-2026-11-27.sql
```

---

## 13. Rolling back a bad release

The release check only allows versions **higher** than the last one, so a rollback is a **new release containing the old code**:

```bash
git revert <bad-commit>        # or several; creates commits that undo the change
git push origin master         # wait for green checks
npm version patch && git push origin master --follow-tags
```

If the bad release changed data, also restore the database backup ([section 12](#12-backups-and-restore)). WordPress core is always updated to the latest release; to undo a core update: `wp core update --version=<previous> --force` on the server.

---

## 14. Logs and debugging

```bash
curl -s https://takovoberry.blazingsun.space/wp-json/blueberry/v1 | head -c 200   # API up?
wp core version --extra && wp plugin list                                         # versions, active plugins
wp config set WP_DEBUG true --raw && wp config set WP_DEBUG_LOG true --raw && wp config set WP_DEBUG_DISPLAY false --raw
tail -n 100 wp-content/debug.log                                                   # then switch WP_DEBUG back to false
```

PHP errors also appear in **hPanel → Websites → Advanced → PHP error logs**. Failed e-mails are logged there too, as `[Blueberry Mail] failed: …`.

In GitHub: every job writes a **Summary** (test output, release notes, files deployed, smoke-test result).

---

## 15. Troubleshooting

| Symptom | Cause / fix |
|---|---|
| Deploy: `Permission denied (publickey)` | Public key not on the server, or `SSH_PRIVATE_KEY` incomplete (must include the BEGIN/END lines) |
| Deploy: `Host key verification failed` | The server's SSH key changed. Compare with hPanel → SSH Access fingerprints and update `deploy/known_hosts` |
| Deploy: `SSH_HOST: missing` (or another name) | A GitHub variable/secret is not set or misspelled ([6.2](#62-github-variables-and-secrets)) |
| `wp db …`: `Cannot do 'Process::run': … proc_open() … disabled` | Hostinger blocks it; use `mysql`/`mysqldump` directly ([section 9](#9-database-wordpress-and-the-plugin-tables)) |
| Deploy: `Cannot connect with the DB_* settings` | `DB_NAME` / `DB_USER` / `DB_HOST` / `DB_PASSWORD` do not match hPanel → Databases. Nothing on the server was changed |
| Deploy: `WP_ADMIN_USER: missing (needed to install WordPress)` | First deploy without the `WP_ADMIN_*` secrets ([6.2](#62-github-variables-and-secrets)) |
| Release check: `package.json at this tag says …` | Tag and version differ: use `npm version …` to create the tag |
| Release check: `the "Version:" header … says …` | `package.json` was bumped by hand without the plugin header: use `npm version`, or run `node scripts/sync-plugin-version.mjs` and commit |
| `npm version`: `Git working directory not clean` | Commit or stash your changes first |
| Release check: `must be higher than vX.Y.Z` | Bump the version; older versions cannot be deployed |
| Release check: `not on master` | Merge into `master` first, then tag that commit |
| API returns 503 "Briefly unavailable" | A deploy failed during maintenance ([section 10](#10-maintenance-mode-and-downtime)): fix and redeploy, or `wp maintenance-mode deactivate` |
| Smoke test: `wp-config.php is public` | PHP is not executing in that folder — **check immediately** in hPanel (PHP version, handler) |
| Smoke test: HTTP 403/429 from the runner | Hostinger's bot protection blocked GitHub's IP; open the site yourself — if it works, redeploy later |
| `/wp-json/…` returns 404 | Pretty permalinks / `.htaccess` missing: `wp rewrite structure '/%postname%/' --hard` |
| Login works locally but not in production | Different users/passwords per environment; check the user exists in production wp-admin |
| Integration test: `Conflict. The container name "/blueberry_db" is already in use` | Your local stack is running: `docker compose down` first (data is kept) |
| Local: `Invalid MySQL server upgrade` | `mysql:latest` jumped too far ([2.5](#25-upgrading-mysql-locally)) |

---

## 16. Reference

| What | Where |
|---|---|
| Pipeline | `.github/workflows/ci-cd.yml` |
| Release rules | `scripts/ci/check-release.sh` (tests: `tests/ci/check-release.test.sh`) |
| Version bump | `npm version …` → `scripts/sync-plugin-version.mjs` (tests: `tests/ci/npm-version.test.sh`) |
| Bundle builder | `scripts/build-release.sh` (tests: `tests/ci/build-release.test.sh`) |
| Deploy | `scripts/deploy.sh` — env: `SSH_HOST SSH_PORT SSH_USER DEPLOY_PATH SSH_KEY_FILE DB_NAME DB_USER DB_PASSWORD DB_HOST` (+ `WP_ADMIN_*` on first deploy; optional `SITE_URL WP_CLI RELEASE_DIR KNOWN_HOSTS_FILE`) |
| CI integration test | `scripts/ci/integration-test.sh` |
| Job-summary helper | `scripts/ci/summary.sh` |
| Pinned SSH host keys | `deploy/known_hosts` (Hostinger, `46.202.158.29:65002`) |
| Server | `u383076216@46.202.158.29 -p 65002`, folder `domains/blazingsun.space/public_html/takovoberry` |
| Database | MariaDB 11.8, `u383076216_takovoberry` @ `localhost` |
| Local proxy | `~/Desktop/reverse-proxy` (`nginx.conf`, `certs/takovoberry*.pem`) |
| API documentation | `docs/api.md`, `docs/postman_collection.json` |
