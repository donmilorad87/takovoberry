# Backend Developer Documentation

## Overview
The backend is a WordPress plugin (`blueberry-rest-api`) that exposes a
headless REST API and generates PDF email reports. It uses a custom ORM
(`dbout/wp-orm`) and stores data in dedicated `blueberry_*` tables.

## Plugin entrypoint
- `backend/blueberry-rest-api/blueberry-rest-api.php`
  - loads Composer autoload
  - boots `Blueberry\Plugin`

## Boot sequence
`Blueberry\Plugin::init()`:
- registers DB schema on activation
- registers REST routes
- configures SMTP via `phpmailer_init`
- registers admin dashboard menu

## Database schema
Tables are created by `Blueberry\Database\Schema`:
- `blueberry_plantations`
- `blueberry_todos`
- `blueberry_visits`
- `blueberry_infrastructure`
- `blueberry_transactions`
- `blueberry_water_analyses`
- `blueberry_soil_analyses`
- `blueberry_sap_analyses`
- `blueberry_settings` (plugin settings, including SMTP + JWT secret)

The settings table schema:
- `setting_key` (PRIMARY KEY)
- `setting_value`
- `updated_at`

## Models
Located in `backend/blueberry-rest-api/src/Models/` and mapped to the tables
above. Each model is used by a corresponding REST controller.

## REST routes
All routes are under `/wp-json/blueberry/v1` and (except `/login`) require JWT.
Routes are registered in `Blueberry\Rest\Routes`.

### Auth
- `POST /login`
- `GET /me`

### CRUD resources
- Plantations: `/plantations`, `/plantations/{id}`
- Todos: `/todos`, `/todos/{id}`
- Visits: `/plantations/{plantation_id}/visits`, `/visits/{id}`
- Infrastructure: `/plantations/{plantation_id}/infrastructure`, `/infrastructure/{id}`
- Transactions: `/plantations/{plantation_id}/transactions`, `/transactions/{id}`
- Water analyses: `/plantations/{plantation_id}/water-analyses`, `/water-analyses/{id}`
- Soil analyses: `/plantations/{plantation_id}/soil-analyses`, `/soil-analyses/{id}`
- SAP analyses: `/plantations/{plantation_id}/sap-analyses`, `/sap-analyses/{id}`

### Timeline
- `GET /plantations/{plantation_id}/timeline`

### Media
- `POST /media` (multipart file upload; images + PDFs)

### Email reports
- `POST /emails/visits`
- `POST /emails/infrastructure`
- `POST /emails/analyses`
- `POST /emails/timeline`

## Controllers
Controllers live in `backend/blueberry-rest-api/src/Rest/`.

### ResourceController
Base CRUD controller. Handles:
- ownership checks by `wp_user`
- JSON normalization for fields (e.g., visit `todo`)
- URL, boolean, int, float, and textarea sanitization

### VisitController
Custom JSON normalization for `todo` and image normalization.

### TimelineController
Combines visits + analyses into a single array sorted by date desc.

### EmailController
Accepts payloads from Flutter and generates PDFs using `PdfReportBuilder`.
Sends emails via `wp_mail` with PDF attachment.

## JWT
`Blueberry\Support\Jwt` handles token issuance and verification.
The signing secret comes from plugin settings (`jwt_secret`).
If not set, it falls back to `wp_salt('blueberry_jwt')`.

## Mail configuration
SMTP settings are stored in `blueberry_settings` and configured via the
WordPress admin dashboard. `Blueberry\Support\Mailer` reads settings and
configures PHPMailer on `phpmailer_init`.

## PDF generation
`Blueberry\Support\PdfReportBuilder` uses `mpdf/mpdf` and `setasign/fpdi` to:
- render a styled HTML report (logo + tables)
- append uploaded analysis PDFs after a divider line
- embed remote images into the PDF via temporary downloads

The logo file is stored at:
`backend/blueberry-rest-api/assets/takovoberry-logo.svg`

## Admin dashboard
`Blueberry\Admin\Dashboard` adds a WordPress admin page with two tabs:
- **Configurations**: SMTP fields + JWT secret
- **API documentation**: endpoints, methods, and descriptions

## Security / ownership
- All CRUD queries are filtered by `wp_user`.
- Plantation ownership is enforced for nested resources.
- JWT verification uses HMAC SHA-256.

## Local development
```
cd backend/blueberry-rest-api
composer install
```
Activate plugin in WordPress admin to create tables.

## Tests
```
cd backend/blueberry-rest-api
vendor/bin/phpunit
```
Integration tests (requires running WP container):
```
BASE_URL=http://localhost:9080/wp-json/blueberry/v1 \
WP_USER=admin WP_PASS=password \
backend/blueberry-rest-api/tests/integration/wordpress_container_test.sh
```
