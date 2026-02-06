# Blueberry Plantation Management App — Requirements (Refined v2)

> **Goal:** Build a multi-platform (desktop + mobile) plantation management app for blueberry production.  
> **Backend:** WordPress plugin exposing custom WP REST API endpoints (headless).  
> **Frontend:** Flutter (Windows / macOS / Linux / Android / iOS).  
> **Local Dev:** Docker Compose (WordPress + MySQL + Flutter toolchain container).  
> **Reference Plugin Architecture:** Must follow the same architectural style as:  
> `wp-next-headless/wp-content/plugins/gambling-rest-api`  
> https://github.com/donmilorad87/wp-next-headless/tree/master/wp-content/plugins/gambling-rest-api and use dbout/wp-orm for creating models

---

## 1) Product overview

### 1.1 Users & workflow
- A user logs into the Flutter app using **WordPress username + password**.
- After login, the app receives:
  - a **JWT token**
  - the **WordPress user ID**
  - basic user metadata (username, display name, etc.)
- User then manages:
  - multiple **Plantations**
  - per-plantation: **Todos**, **Infrastructure**, **Transactions**, **Visits**, and PDF **Analyses** (Water/Soil/Sap).

### 1.2 Key principles
- **Headless:** WordPress acts as API + media library backend. No custom WP theme UI required.
- **Per-user data isolation:** A user can only access their own records (`wp_user` ownership), unless admin override is intentionally enabled.
- **Media storage:** Images and PDFs are uploaded to WordPress Media Library; tables store final URLs.

---

## 2) Tech stack & constraints

### 2.1 Backend
- WordPress plugin that exposes REST endpoints under a custom namespace, e.g.:
  - `/wp-json/blueberry/v1/...`
- Database: MySQL
- Models/DB access: composer package `dbout/wp-orm` (must be used to define models and queries)
- Plugin must follow the same patterns as the reference plugin architecture:
  - composer autoloading
  - Models folder
  - REST controllers/routes registration
  - Activation hook creates DB tables

### 2.2 Authentication
- JWT-based authentication is required for **all protected routes**.
- Inside of worpress plugin you will create everything that is needed for the JWT Authentication for WP REST API, you will not use any plugin for that, create rest route that will check if wp user provided by credentials is the actual user from wordpress database. something simmilar like JWT Authentication for WP REST API plugin, but do not use that plugin, you create needed routes.
-  **the Flutter app must log in via a login endpoint provided by OUR plugin** (see section 6.2).

### 2.3 Frontend
- Flutter application targeting:
  - Desktop: Windows/macOS/Linux
  - Mobile: Android/iOS
- App branding:
  - Logo SVG: https://takovoberry.com/wp-content/uploads/2020/12/TakovoBerry-logo.svg

### 2.4 Local development
- Provide Dockerfiles + `docker-compose.yml`:
  - WordPress service
  - MySQL service
  - Flutter service (dev/build toolchain container)

---

## 3) Data model (tables)

> **Important refinement:** To support relations, every “child” table must include **`plantation_id`** (FK reference).  
> Each table must also include a primary key `id`.  
> Recommended: `created_at` and `updated_at` fields for ordering/auditing.

### 3.1 `plantations`
**Fields**
- `id` (PK, bigint)
- `name` (text)
- `geo_location` (text) — `"lat,lng"` e.g. `"44.026537327229036,20.47431364146549"`
- `area` (text)
- `type` (text)
- `owner` (text)
- `todo_list` (text) — stringified JSON array of todo IDs, e.g. `"[1,5,9]"`
- `wp_user` (bigint) — owner/creator WP user id
- `created_at` (datetime, optional)
- `updated_at` (datetime, optional)

### 3.2 `todos`
**Fields**
- `id` (PK)
- `name` (text)
- `wp_user` (bigint)
- `created_at`, `updated_at` (optional)

**Note:** A plantation “uses” todos by storing selected todo IDs in `plantations.todo_list`.

### 3.3 `visits`
**Fields**
- `id` (PK)
- `plantation_id` (FK → plantations.id)
- `date` (text ISO)
- `phenophase` (text)
- `todo` (text) — minified JSON text (see section 5.4)
- `note` (text)
- `wp_user` (bigint)
- `created_at`, `updated_at` (optional)

### 3.4 `infrastructure`
**Fields**
- `id` (PK)
- `plantation_id` (FK)
- `name` (text)
- `quantity` (number)
- `wp_user` (bigint)
- `created_at`, `updated_at` (optional)

### 3.5 `transactions`
**Fields**
- `id` (PK)
- `plantation_id` (FK)
- `date` (text ISO)
- `value` (float/decimal)
- `description` (text)
- `paid` (bool)
- `wp_user` (bigint)
- `created_at`, `updated_at` (optional)

### 3.6 `water_analyses`
**Fields**
- `id` (PK)
- `plantation_id` (FK)
- `url` (text) — PDF URL
- `date` (text ISO)
- `wp_user` (bigint)
- `created_at`, `updated_at` (optional)

### 3.7 `soil_analyses`
**Fields**
- `id` (PK)
- `plantation_id` (FK)
- `url` (text) — PDF URL
- `date` (text ISO)
- `wp_user` (bigint)
- `created_at`, `updated_at` (optional)

### 3.8 `sap_analyses`
**Fields**
- `id` (PK)
- `plantation_id` (FK)
- `url` (text) — PDF URL
- `date` (text ISO)
- `wp_user` (bigint)
- `created_at`, `updated_at` (optional)

---

## 4) Business rules

### 4.1 Plantation creation
- Create plantation using:
  - name, geo_location, area, type, owner
- Assign todos during creation via popup selector:
  - popup lists all todos for the user
  - selected todos saved to `todo_list` (stringified JSON of todo IDs)

### 4.2 Todo selection per plantation
- Todo tab shows:
  - all todos belonging to the user
  - checkbox indicates whether each todo is selected for the current plantation
- Checking/unchecking updates the plantation’s `todo_list`.

### 4.3 Infrastructure / Transactions / Visits / Analyses
- All items are scoped to a plantation (`plantation_id`)
- CRUD operations for each entity
- Visit and Analyses include media uploads stored in WP Media Library

---

## 5) Visits: detailed requirements

### 5.1 Visit form fields
- `date`: date picker (store ISO string)
- `phenophase`: text input
- `todos`: list of todos selected for the plantation (from `todo_list`)
- `note`: final note textarea

### 5.2 Per-todo visit sub-form
When user taps a todo:
- show a sub-form containing:
  - label: todo name
  - `mark`: input (string/number)
  - `comment`: textarea
  - `images`: upload one or more images
    - desktop: filesystem
    - mobile: filesystem and camera
- images upload to WordPress Media Library
- user can append images later

### 5.3 Visit list
- List visits per plantation
- Each item has edit + delete

### 5.4 Stored JSON format (`visits.todo`)
Store **minified JSON text** in the `todo` field, example:

```json
[
  {
    "name": "glodari",
    "mark": "5",
    "comment": "Odlicno stanje, nema glodara",
    "image": ["https://example.com/wp-content/uploads/....jpg"]
  }
]
```

Notes:
- Use the key `image` (not `immage`) for consistency.
- Frontend parses this string into JSON objects.
- Backend should validate JSON format (and apply reasonable size limits).

---

## 6) REST API requirements (WordPress plugin)

### 6.1 Namespace
- Use a plugin namespace, e.g.: `/wp-json/blueberry/v1`

### 6.2 Authentication & login (REQUIRED)

#### 6.2.1 Login endpoint (public)
The Flutter app MUST log in via a plugin endpoint.

- `POST /blueberry/v1/login`

**Request body**
- `username` (string)
- `password` (string)

**Response (success)**
- `token` (string) — JWT Bearer token
- `user_id` (int)
- `username` (string)
- `display_name` (string, optional)
- `roles` (array, optional)
- `expires_in` (int seconds, optional)

**Response (failure)**
- 401 + error payload:
  - invalid credentials
  - user disabled (if applicable)

**Implementation note**
- Internally, this endpoint may:
  - check if provided credentials are good and matching the one that wordpress is haveing inputed inside.
  - generate JWT using the same JWT mechanism (e.g., “JWT Authentication for WP REST API”), **or**
  - proxy/bridge to the JWT plugin token generation (must remain compatible and stable)

#### 6.2.2 Protected endpoints
All other endpoints are protected and require:
- `Authorization: Bearer <JWT>`

If JWT is missing/invalid:
- return 401 / 403 accordingly.

#### 6.2.3 Optional helper endpoint (recommended)
- `GET /blueberry/v1/me`
  - returns user info based on JWT (helps Flutter restore session)

### 6.3 CRUD endpoints (protected)

> Exact route naming can vary, but must be consistent.

#### Plantations
- `GET    /plantations`
- `POST   /plantations`
- `GET    /plantations/{id}`
- `PUT    /plantations/{id}`
- `DELETE /plantations/{id}`

#### Todos
- `GET    /todos`
- `POST   /todos`
- `GET    /todos/{id}`
- `PUT    /todos/{id}`
- `DELETE /todos/{id}`

#### Visits
- `GET    /plantations/{plantation_id}/visits`
- `POST   /plantations/{plantation_id}/visits`
- `GET    /visits/{id}`
- `PUT    /visits/{id}`
- `DELETE /visits/{id}`

#### Infrastructure
- `GET    /plantations/{plantation_id}/infrastructure`
- `POST   /plantations/{plantation_id}/infrastructure`
- `GET    /infrastructure/{id}`
- `PUT    /infrastructure/{id}`
- `DELETE /infrastructure/{id}`

#### Transactions
- `GET    /plantations/{plantation_id}/transactions`
- `POST   /plantations/{plantation_id}/transactions`
- `GET    /transactions/{id}`
- `PUT    /transactions/{id}`
- `DELETE /transactions/{id}`

#### Water analyses
- `GET    /plantations/{plantation_id}/water-analyses`
- `POST   /plantations/{plantation_id}/water-analyses`
- `GET    /water-analyses/{id}`
- `PUT    /water-analyses/{id}`
- `DELETE /water-analyses/{id}`

#### Soil analyses
- `GET    /plantations/{plantation_id}/soil-analyses`
- `POST   /plantations/{plantation_id}/soil-analyses`
- `GET    /soil-analyses/{id}`
- `PUT    /soil-analyses/{id}`
- `DELETE /soil-analyses/{id}`

#### Sap analyses
- `GET    /plantations/{plantation_id}/sap-analyses`
- `POST   /plantations/{plantation_id}/sap-analyses`
- `GET    /sap-analyses/{id}`
- `PUT    /sap-analyses/{id}`
- `DELETE /sap-analyses/{id}`

### 6.4 Timeline endpoint (protected)
For the “full timeline list” view:

- `GET /plantations/{plantation_id}/timeline`

**Response**
- Combined array (visits + analyses), sorted by `date` descending.
- Each event includes:
  - `type`: `"visit" | "water_analysis" | "soil_analysis" | "sap_analysis"`
  - `date`
  - `id`
  - `payload` (minimal details to render the UI)

### 6.5 Media upload
Images (visit todo photos) and PDF uploads (analyses) must upload to WP Media Library.

Two acceptable approaches:

**A) Use WordPress core media endpoint**
- Upload to `POST /wp-json/wp/v2/media` with Bearer JWT.
- Store returned `source_url`.

**B) Plugin proxy endpoint**
- `POST /blueberry/v1/media` (multipart)
- Plugin stores media via WP APIs and returns `url`.

---

## 7) Flutter UI/UX requirements

### 7.1 Login (FIRST screen)
- User sees login form:
  - username
  - password
- On submit:
  - call `POST /blueberry/v1/login`
  - store JWT + user_id in Flutter state + secure storage (recommended)
- After login, open the main app navigation.

### 7.2 Navigation
- App has navigation menu with items:
  - Plantations
  - Timeline

### 7.3 Plantations list
- “Add Plantation” button
- List of plantations
- Clicking a plantation opens plantation details

### 7.4 Add/Edit Plantation
- Form:
  - name, geo_location, area, type, owner
  - “Add todos” popup with checkbox list (user todos)
- Selected todo IDs saved into `todo_list`.

### 7.5 Plantation details (tabs)
Tabs:
- Todos
- Infrastructure
- Transactions
- Visits
- Water analysis
- Soil analysis
- Sap analysis

Each tab includes:
- Add button
- List of items
- Every list item need to have Edit + delete actions

### 7.6 Timeline view
- First show list of plantations
- Select one plantation → show merged timeline:
  - visits + water/soil/sap analyses
  - sorted by date desc (newest at top)

---

## 8) Docker & configuration requirements

### 8.1 Compose services
- `db` (MySQL)
- `wordpress` (WordPress + PHP)
- optional `phpmyadmin` (recommended for dev)
- `flutter` (Flutter SDK)

### 8.2 Required environment configuration
- DB connection vars for WordPress
- JWT settings configured in the WordPress Blueberry dashboard (JWT secret stored in plugin settings table).
- `JWT_AUTH_CORS_ENABLE` enabled in WordPress config for dev.
- Plugin folder mounted into WordPress container.

### 8.3 Developer setup
- `docker compose up`
- install WordPress through browser
- install composer deps inside plugin folder:
  - `composer install`
- activate the plugin (creates tables)
- verify login + CRUD endpoints with Postman/Insomnia

---

## 9) Acceptance criteria (definition of done)

### Backend
- [ ] Plugin activation creates all required tables.
- [ ] Login endpoint works: returns JWT + user data for valid credentials.
- [ ] All other endpoints reject requests without valid JWT (401/403).
- [ ] CRUD endpoints implemented for all entities.
- [ ] Ownership enforcement (`wp_user`) is applied.
- [ ] Timeline endpoint returns merged, date-sorted events.
- [ ] Media uploads work for images + PDFs (returns URLs).
- [ ] API routes documented (request/response examples).

### Frontend
- [ ] Login screen works and persists session token.
- [ ] Navigation includes Plantations + Timeline.
- [ ] Plantation CRUD + todo selector popup works.
- [ ] All plantation tabs implement add/list/edit/delete.
- [ ] Visit creation supports per-todo marks/comments/multi-image upload.
- [ ] Timeline merges visits + analyses and sorts correctly.

### DevOps
- [ ] `docker compose up` starts MySQL + WordPress (+ optional phpMyAdmin).
- [ ] Plugin mounted and activatable.
- [ ] Flutter container can run `flutter pub get` + `flutter test`.

---

## 10) References
- Architecture example:  
  https://github.com/donmilorad87/wp-next-headless/tree/master/wp-content/plugins/gambling-rest-api
- App logo:  
  https://takovoberry.com/wp-content/uploads/2020/12/TakovoBerry-logo.svg
- WordPress REST API handbook:  
  https://developer.wordpress.org/rest-api/
