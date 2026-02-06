# Blueberry REST API Examples

Base URL (local Docker): `http://localhost:9080/wp-json/blueberry/v1`

All protected endpoints require:
```
Authorization: Bearer <JWT>
```

## WordPress admin configuration

SMTP settings and JWT secret are configured in WordPress admin under **Blueberry → Configurations**.
These settings are stored in the plugin settings table and used for all outgoing emails and token signing.
See `docs/ui.md` for language/theme switcher details and email report behavior.

## Auth

### POST /login
Request:
```json
{
  "username": "demo",
  "password": "secret"
}
```
Response:
```json
{
  "token": "<jwt>",
  "user_id": 5,
  "username": "demo",
  "display_name": "Demo User",
  "roles": ["subscriber"],
  "expires_in": 86400
}
```

### GET /me
Request: (no body)
Response:
```json
{
  "user_id": 5,
  "username": "demo",
  "display_name": "Demo User",
  "roles": ["subscriber"]
}
```

## Plantations

### GET /plantations
Response:
```json
[
  {
    "id": 1,
    "name": "North Field",
    "geo_location": "44.02,20.47",
    "area": "2ha",
    "type": "Duke",
    "owner": "TakovoBerry",
    "todo_list": "[1,2]",
    "wp_user": 5,
    "created_at": "2026-01-25 10:00:00",
    "updated_at": "2026-01-25 10:00:00"
  }
]
```

### POST /plantations
Request:
```json
{
  "name": "North Field",
  "geo_location": "44.02,20.47",
  "area": "2ha",
  "type": "Duke",
  "owner": "TakovoBerry",
  "todo_list": [1,2]
}
```
Response:
```json
{
  "id": 1,
  "name": "North Field",
  "todo_list": "[1,2]",
  "wp_user": 5
}
```

### GET /plantations/{id}
Response:
```json
{
  "id": 1,
  "name": "North Field",
  "todo_list": "[1,2]"
}
```

### PUT /plantations/{id}
Request:
```json
{
  "name": "North Field - Updated",
  "todo_list": [1,3]
}
```
Response:
```json
{
  "id": 1,
  "name": "North Field - Updated",
  "todo_list": "[1,3]"
}
```

### DELETE /plantations/{id}
Response:
```json
{ "deleted": true, "id": 1 }
```

## Todos

### GET /todos
Response:
```json
[{ "id": 1, "name": "Irrigate", "wp_user": 5 }]
```

### POST /todos
Request:
```json
{ "name": "Irrigate" }
```
Response:
```json
{ "id": 1, "name": "Irrigate", "wp_user": 5 }
```

### GET /todos/{id}
Response:
```json
{ "id": 1, "name": "Irrigate" }
```

### PUT /todos/{id}
Request:
```json
{ "name": "Irrigate - updated" }
```
Response:
```json
{ "id": 1, "name": "Irrigate - updated" }
```

### DELETE /todos/{id}
Response:
```json
{ "deleted": true, "id": 1 }
```

## Visits

### GET /plantations/{plantation_id}/visits
Response:
```json
[
  {
    "id": 10,
    "plantation_id": 1,
    "date": "2026-01-20",
    "phenophase": "Bud break",
    "todo": "[{\"name\":\"Prune\",\"mark\":\"5\",\"comment\":\"OK\",\"image\":[]}]",
    "note": "Healthy",
    "wp_user": 5
  }
]
```

### POST /plantations/{plantation_id}/visits
Request:
```json
{
  "date": "2026-01-20",
  "phenophase": "Bud break",
  "todo": [
    { "name": "Prune", "mark": "5", "comment": "OK", "image": [] }
  ],
  "note": "Healthy"
}
```
Response:
```json
{ "id": 10, "plantation_id": 1, "date": "2026-01-20" }
```

### GET /visits/{id}
Response:
```json
{ "id": 10, "plantation_id": 1, "date": "2026-01-20" }
```

### PUT /visits/{id}
Request:
```json
{ "note": "Updated note" }
```
Response:
```json
{ "id": 10, "note": "Updated note" }
```

### DELETE /visits/{id}
Response:
```json
{ "deleted": true, "id": 10 }
```

## Infrastructure

### GET /plantations/{plantation_id}/infrastructure
Response:
```json
[{ "id": 3, "plantation_id": 1, "name": "Drip line", "quantity": 100, "wp_user": 5 }]
```

### POST /plantations/{plantation_id}/infrastructure
Request:
```json
{ "name": "Drip line", "quantity": 100 }
```
Response:
```json
{ "id": 3, "plantation_id": 1, "name": "Drip line", "quantity": 100 }
```

### GET /infrastructure/{id}
Response:
```json
{ "id": 3, "plantation_id": 1, "name": "Drip line", "quantity": 100 }
```

### PUT /infrastructure/{id}
Request:
```json
{ "quantity": 120 }
```
Response:
```json
{ "id": 3, "quantity": 120 }
```

### DELETE /infrastructure/{id}
Response:
```json
{ "deleted": true, "id": 3 }
```

## Transactions

### GET /plantations/{plantation_id}/transactions
Response:
```json
[{ "id": 7, "plantation_id": 1, "date": "2026-01-10", "value": 120.5, "paid": 1 }]
```

### POST /plantations/{plantation_id}/transactions
Request:
```json
{ "date": "2026-01-10", "value": 120.5, "description": "Fertilizer", "paid": true }
```
Response:
```json
{ "id": 7, "plantation_id": 1, "date": "2026-01-10", "value": 120.5 }
```

### GET /transactions/{id}
Response:
```json
{ "id": 7, "date": "2026-01-10", "value": 120.5 }
```

### PUT /transactions/{id}
Request:
```json
{ "paid": false }
```
Response:
```json
{ "id": 7, "paid": 0 }
```

### DELETE /transactions/{id}
Response:
```json
{ "deleted": true, "id": 7 }
```

## Water Analyses

### GET /plantations/{plantation_id}/water-analyses
Response:
```json
[{ "id": 21, "plantation_id": 1, "url": "https://example.com/water.pdf", "date": "2026-01-05" }]
```

### POST /plantations/{plantation_id}/water-analyses
Request:
```json
{ "url": "https://example.com/water.pdf", "date": "2026-01-05" }
```
Response:
```json
{ "id": 21, "plantation_id": 1, "url": "https://example.com/water.pdf" }
```

### GET /water-analyses/{id}
Response:
```json
{ "id": 21, "url": "https://example.com/water.pdf", "date": "2026-01-05" }
```

### PUT /water-analyses/{id}
Request:
```json
{ "date": "2026-01-06" }
```
Response:
```json
{ "id": 21, "date": "2026-01-06" }
```

### DELETE /water-analyses/{id}
Response:
```json
{ "deleted": true, "id": 21 }
```

## Soil Analyses

### GET /plantations/{plantation_id}/soil-analyses
Response:
```json
[{ "id": 31, "plantation_id": 1, "url": "https://example.com/soil.pdf", "date": "2026-01-03" }]
```

### POST /plantations/{plantation_id}/soil-analyses
Request:
```json
{ "url": "https://example.com/soil.pdf", "date": "2026-01-03" }
```
Response:
```json
{ "id": 31, "plantation_id": 1, "url": "https://example.com/soil.pdf" }
```

### GET /soil-analyses/{id}
Response:
```json
{ "id": 31, "url": "https://example.com/soil.pdf", "date": "2026-01-03" }
```

### PUT /soil-analyses/{id}
Request:
```json
{ "date": "2026-01-04" }
```
Response:
```json
{ "id": 31, "date": "2026-01-04" }
```

### DELETE /soil-analyses/{id}
Response:
```json
{ "deleted": true, "id": 31 }
```

## Sap Analyses

### GET /plantations/{plantation_id}/sap-analyses
Response:
```json
[{ "id": 41, "plantation_id": 1, "url": "https://example.com/sap.pdf", "date": "2026-01-02" }]
```

### POST /plantations/{plantation_id}/sap-analyses
Request:
```json
{ "url": "https://example.com/sap.pdf", "date": "2026-01-02" }
```
Response:
```json
{ "id": 41, "plantation_id": 1, "url": "https://example.com/sap.pdf" }
```

### GET /sap-analyses/{id}
Response:
```json
{ "id": 41, "url": "https://example.com/sap.pdf", "date": "2026-01-02" }
```

### PUT /sap-analyses/{id}
Request:
```json
{ "date": "2026-01-05" }
```
Response:
```json
{ "id": 41, "date": "2026-01-05" }
```

### DELETE /sap-analyses/{id}
Response:
```json
{ "deleted": true, "id": 41 }
```

## Timeline

### GET /plantations/{plantation_id}/timeline
Response:
```json
[
  { "type": "water_analysis", "date": "2026-01-10", "id": 21, "payload": { "url": "https://example.com/water.pdf" } },
  { "type": "visit", "date": "2026-01-05", "id": 10, "payload": { "phenophase": "Bud break" } }
]
```

## Email Reports

These endpoints generate a PDF with the TakovoBerry logo and email it as an attachment.

### POST /emails/visits
Request:
```json
{
  "to": "farmer@example.com",
  "plantation_id": 1,
  "plantation_name": "North Field",
  "visits": [
    {
      "id": 10,
      "date": "2026-01-20",
      "phenophase": "Bud break",
      "note": "Healthy",
      "image": "https://example.com/photo.jpg",
      "todo": [
        {
          "name": "Prune",
          "mark": "5",
          "comment": "OK",
          "images": ["https://example.com/todo.jpg"]
        }
      ]
    }
  ]
}
```
Response:
```json
{ "sent": true }
```

### POST /emails/infrastructure
Request:
```json
{
  "to": "farmer@example.com",
  "plantation_id": 1,
  "plantation_name": "North Field",
  "items": [
    { "name": "Drip line", "quantity": 100, "image": "https://example.com/item.jpg" }
  ]
}
```
Response:
```json
{ "sent": true }
```

### POST /emails/analyses
Request:
```json
{
  "to": "farmer@example.com",
  "plantation_id": 1,
  "plantation_name": "North Field",
  "analyses": [
    { "type": "water", "date": "2026-01-05", "url": "https://example.com/water.pdf" },
    { "type": "soil", "date": "2026-01-03", "url": "https://example.com/soil.pdf" }
  ]
}
```
Response:
```json
{ "sent": true }
```

### POST /emails/timeline
Request:
```json
{
  "to": "farmer@example.com",
  "plantation_id": 1,
  "plantation_name": "North Field",
  "events": [
    { "type": "visit", "date": "2026-01-05", "id": 10, "payload": { "phenophase": "Bud break", "todo": [] } },
    { "type": "water_analysis", "date": "2026-01-10", "id": 21, "payload": { "url": "https://example.com/water.pdf" } }
  ]
}
```
Response:
```json
{ "sent": true }
```

## Media

### POST /media
Request: multipart form-data with `file`
Response:
```json
{ "id": 999, "url": "https://example.com/wp-content/uploads/2026/01/photo.jpg" }
```

## Postman

Import `docs/postman_collection.json` into Postman. Set the `base_url` collection variable if your WordPress container uses a different host/port.
