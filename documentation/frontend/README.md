# Frontend Developer Documentation

## Overview
The Flutter client is a Material 3 app that talks to the WordPress REST API under
`/wp-json/blueberry/v1`. It supports login, plantation management, visit capture,
analysis uploads, timeline viewing, and email report requests.

## Project layout
```
frontend/
  lib/
    app.dart                App root + session bootstrap
    main.dart               Entry point (.env load)
    config/app_config.dart  Base URL + TLS config
    models/                 Data models (user session)
    screens/                Top-level screens
    services/               API client + session store
    widgets/                Feature tabs + shared widgets
  assets/                   SVG logos/icons
  test/                     Flutter widget tests
```

## Configuration
The app loads a local `.env` file at runtime.

Supported keys:
- `base_url` (required): Base WordPress URL (e.g. `http://localhost:9080`).
  The client automatically appends `/wp-json/blueberry/v1` if missing.
- `allow_insecure_certs` (optional): `true|1|yes` to allow self-signed TLS.

Implementation:
- `main.dart` loads `.env` via `flutter_dotenv`.
- `AppConfig` in `lib/config/app_config.dart` derives the API base URL.

## App startup flow
1. `main()` loads `.env`, configures TLS override (optional), starts the app.
2. `TakovoBerryApp` boots `AppBootstrap` which loads stored session.
3. If no session, `LoginScreen` is shown; otherwise `HomeShell`.

## Navigation
- `HomeShell` hosts two primary routes:
  - **Plantations** (list + detail)
  - **Timeline** (cross-entity timeline)
- `AppNavigationShell` renders a sidebar on wide layouts and a bottom nav on
  narrow screens.

## Screens and tabs
### Login
`LoginScreen` validates username/password and calls `/login`. On success it
stores the `UserSession` via `SessionStore`.

### Plantations
`PlantationsScreen` lists plantations and supports create/edit/delete.
Each plantation opens `PlantationDetailScreen`.

### Plantation detail tabs
`PlantationDetailScreen` contains these tabs:
- **Todos**: select which todos are active for visit capture.
- **Infrastructure**: CRUD + email report (no selection required).
- **Transactions**: CRUD for finance items.
- **Visits**: CRUD; per-todo notes/images; email report supports multi-select.
- **Water / Soil / SAP analysis**: PDF upload + email report supports multi-select.

### Timeline
`TimelineScreen` shows combined visits + analyses for a plantation.
Users can multi-select entries and send a combined PDF report.

## Email report UX
- **Visits**: checkbox per visit and a send-email button appears when selected.
- **Analyses**: checkbox per analysis and a send-email button appears when selected.
- **Infrastructure**: send-email button always available (disabled when no items).
- **Timeline**: checkbox per event and a send-email button appears when selected.
- Email dialog is `showEmailPrompt()` in `lib/widgets/email_prompt.dart`.

## PDF and image previews
- PDF previews use `syncfusion_flutter_pdfviewer`.
- Image lightbox previews are provided in `TimelineScreen` (visit details).

## API client
`ApiClient` handles all HTTP calls. Highlights:
- JWT is sent via `Authorization: Bearer <token>`.
- Media uploads use multipart form-data via `uploadMediaBytes`.
- Email endpoints:
  - `/emails/visits`
  - `/emails/infrastructure`
  - `/emails/analyses`
  - `/emails/timeline`

## State management
The app uses local `StatefulWidget` state plus `ValueNotifier` for session.
There is no global state management library (e.g. Provider/Bloc).

## Styling
- Material 3 theme with seed color `#2B6F3E`.
- Common layout spacing is 12-24px.
- Cards use rounded corners (12px) and light dividers.

## Running locally
```
cd frontend
flutter pub get
flutter run
```
For web + Playwright:
```
flutter run -d chrome --web-port=8085 --web-renderer html --enable-semantics
```

## Tests
```
cd frontend
flutter test
```
Key tests live in `frontend/test/`:
- email prompt validation
- login validation
- visit / analysis / infrastructure email flows
- timeline selection

## Developer tips
- Use `ApiClient` methods instead of raw HTTP.
- Normalize JSON payloads for `todo` in visits (array or JSON string supported).
- Keep media URLs in backend models; store assets in Flutter only for UI icons.
