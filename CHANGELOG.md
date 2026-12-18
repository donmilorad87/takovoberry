# Changelog

All notable changes to TakovoBerry. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
versions: [SemVer](https://semver.org/). Newest first.

## [Unreleased]
### Fixed
- Deploys no longer fail when the WordPress core update has already lifted maintenance mode; maintenance is turned back on after the update, and the smoke test runs again.
### Changed
- CI runs only the test groups named in a `[test: …]` flag in the commit message or pull request title; without a flag, and on release tags, every group runs.

## [0.1.5] - 2026-12-18
### Security
- Failed logins are limited per address and username, and sign-in tokens without an expiry or of a deleted user are refused.
- Report e-mails are limited to 20 per user per hour, and error details are no longer sent to the app.
- PDF reports read files only from the uploads folder, and fetch from local addresses only in local development.
- A release build of the app never turns off TLS certificate checks.
### Fixed
- The app logs session storage errors instead of hiding them.
- CI runs every selected PHPUnit file, not only the first one.
### Changed
- Coding standard: WordPress Coding Standards and PHPStan for the plugin, `.editorconfig`, `npm run lint` and a CI lint job.
- Tests are split into feature groups that can run alone, locally and in CI.
- Licensed under PolyForm Noncommercial 1.0.0.

## [0.1.4] - 2026-12-03
### Added
- Server screen in the app to choose which backend it talks to.
- A default admin account is created on a fresh install, and SMTP mail is configured from environment settings.

## [0.1.3] - 2026-11-27
### Fixed
- The first install sets permalinks without a step the live host blocks, and a site left half-installed by an interrupted deploy is repaired.

## [0.1.2] - 2026-11-27
### Fixed
- The deploy's "is WordPress installed?" check no longer needs a step the live host blocks, so the first deploy completes.

## [0.1.1] - 2026-11-27
### Added
- First release: plantation management for blueberry growers, a headless WordPress backend with the Blueberry REST API plugin and a Flutter app.
- Release tags deploy to takovoberry.blazingsun.space; the release version is kept in step with the plugin's version header.

[Unreleased]: https://github.com/donmilorad87/takovoberry/compare/v0.1.5...HEAD
[0.1.5]: https://github.com/donmilorad87/takovoberry/compare/v0.1.4...v0.1.5
[0.1.4]: https://github.com/donmilorad87/takovoberry/compare/v0.1.3...v0.1.4
[0.1.3]: https://github.com/donmilorad87/takovoberry/compare/v0.1.2...v0.1.3
[0.1.2]: https://github.com/donmilorad87/takovoberry/compare/v0.1.1...v0.1.2
[0.1.1]: https://github.com/donmilorad87/takovoberry/releases/tag/v0.1.1
