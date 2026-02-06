# Tests Documentation

## Overview
The project has three test suites:
- Backend unit tests (PHPUnit)
- Frontend widget tests (Flutter)
- End-to-end UI tests (Playwright)

## Backend tests (PHPUnit)
Prereqs:
- PHP 8+
- `composer install` in `backend/blueberry-rest-api`

Run unit tests:
```
cd backend/blueberry-rest-api
vendor/bin/phpunit
```

Optional integration test (requires running WordPress via Docker Compose and an admin user):
```
BASE_URL=http://localhost:9080/wp-json/blueberry/v1 \
WP_USER=admin WP_PASS=your_password \
backend/blueberry-rest-api/tests/integration/wordpress_container_test.sh
```

## Frontend tests (Flutter)
Prereqs:
- Flutter SDK installed
- `flutter pub get`

Run widget tests:
```
cd frontend
flutter test
```

## End-to-end tests (Playwright)
Prereqs:
- Backend running (`docker compose up`)
- Flutter web running on port `8085`
- Node.js + Playwright

Start Flutter web:
```
cd frontend
flutter run -d chrome --web-port=8085 --web-renderer html --enable-semantics
```

Install Playwright and run tests:
```
cd e2e
npm install
npx playwright install
npm run test:e2e
```

Optional environment variables for authenticated flows:
```
E2E_USER=admin
E2E_PASS=your_password
E2E_PLANTATION_NAME="Example Plantation"
E2E_EMAIL_TO=recipient@example.com
```

Notes:
- If the E2E env vars are not set, email-flow tests will auto-skip.
- Add new tests in `frontend/test/` and `e2e/tests/` as new features ship.
