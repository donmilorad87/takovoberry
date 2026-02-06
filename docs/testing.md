# Testing Guide

## Backend unit tests (PHPUnit)
From `backend/blueberry-rest-api/`:
```
composer install
vendor/bin/phpunit
```

## Integration test against WordPress container
This hits a running WordPress + MySQL container and exercises login + CRUD.

Requirements:
- WordPress running at `http://localhost:9080`
- Plugin activated
- A valid WP user (`WP_USER` / `WP_PASS`)
- SMTP settings configured under **Blueberry → Configurations** (for email report tests)
- JWT secret configured under **Blueberry → Configurations**

Run:
```
BASE_URL=http://localhost:9080/wp-json/blueberry/v1 \
WP_USER=admin WP_PASS=password \
backend/blueberry-rest-api/tests/integration/wordpress_container_test.sh
```

## Flutter widget tests
Run unit/widget tests from the Flutter app folder.

From `frontend/`:
```
flutter pub get
flutter test
```

## Flutter E2E (Playwright)
E2E tests target Flutter web. Run the app with the HTML renderer and semantics enabled so Playwright can see inputs.

### 1) Run Flutter web
From `frontend/`:
```
flutter run -d chrome --web-port=8085 --web-renderer html --enable-semantics
```

### 2) Run Playwright
From `e2e/`:
```
npm install
npm run test:e2e
```

If your app runs on a different port, update `baseURL` in `e2e/playwright.config.ts`.

### Optional email-flow tests
Email-flow tests require seeded data and credentials. Set:
```
E2E_USER=admin
E2E_PASS=secret
E2E_EMAIL_TO=farmer@example.com
E2E_PLANTATION_NAME="North Field"
```
