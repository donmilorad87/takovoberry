# Repository Guidelines

## Project Overview
This repo targets a headless WordPress backend (custom REST plugin) plus a Flutter client, with Docker Compose for local development. The current source of truth is `initial_requirements.md`.

## Project Structure & Module Organization
- `initial_requirements.md`: product and API spec.
- When adding code, keep it organized as:
  - `backend/` (WordPress plugin source, composer config, models, REST controllers)
  - `frontend/` (Flutter app)
  - `docker/` or top-level `docker-compose.yml` (local services)
  - `docs/` (API examples, setup notes)
Keep media assets under `assets/` within the Flutter app and reference URLs in backend data models.

## Build, Test, and Development Commands
These commands are expected once the stack is in place:
- `docker compose up`: start WordPress + MySQL (+ optional phpMyAdmin) and Flutter toolchain.
- `composer install` (inside plugin folder): install PHP dependencies (e.g., `dbout/wp-orm`).
- `flutter pub get`: fetch Flutter dependencies.
- `flutter test`: run Flutter tests.
- `vendor/bin/phpunit`: run backend tests (if configured).

## Coding Style & Naming Conventions
- PHP: WordPress Coding Standards (tabs; `phpcs.xml.dist`) and PHPStan level 3 (`phpstan.neon.dist`) in the plugin; `npm run lint` runs both. `PascalCase` classes (PSR-4 files), `snake_case` DB columns, REST routes in `kebab-case` under `/blueberry/v1`.
- Dart: `dart format .` for formatting, `snake_case.dart` filenames, `lowerCamelCase` for fields/methods.
- Prefer explicit naming for models and controllers (e.g., `PlantationController`, `VisitModel`).

## Testing Guidelines
- Flutter: place tests in `frontend/test/` and name `*_test.dart`.
- PHP: place tests in `backend/.../tests/` and name `*Test.php`.
- Add tests for auth, ownership checks, and timeline aggregation.

## Commit & Pull Request Guidelines
- No commit history exists yet; use Conventional Commits (e.g., `feat:`, `fix:`, `docs:`, `chore:`).
- PRs should include: concise summary, linked issue, test results, and UI screenshots for Flutter changes.

## Security & Configuration Tips
- Never commit secrets. Use `.env` for local DB creds; configure JWT secret in the WordPress Blueberry dashboard.
- Keep WordPress salts and production credentials out of version control.
