# Flutter E2E (Playwright)

These tests target the Flutter web build. Because Flutter web often renders to a canvas, run with the HTML renderer and semantics enabled so Playwright can see the form fields.

## Run Flutter web
From `frontend/`:
```
flutter run -d chrome --web-port=8085 --web-renderer html --enable-semantics
```

## Run Playwright tests
From `e2e/`:
```
npm install
npm run test:e2e
```

If your app loads on a different port, update `baseURL` in `e2e/playwright.config.ts`.

## Optional email-flow tests
The email-flow tests require valid credentials and at least one plantation with visits/analyses.
Set these environment variables before running Playwright:

```
E2E_USER=admin
E2E_PASS=secret
E2E_EMAIL_TO=farmer@example.com
E2E_PLANTATION_NAME="North Field"
```

If the data is missing, the email-flow test will skip.
