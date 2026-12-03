# Infrastructure Documentation

## Overview
Local development uses Docker Compose to run:
- MySQL
- WordPress + PHP (with the Blueberry plugin mounted)
- Nginx reverse proxy
- phpMyAdmin (optional)
- Flutter SDK container (optional)

## Environment variables
Compose reads variables from the root `.env` file. Use `.env.example` as a
template if you need to recreate it.
```
MYSQL_DATABASE
MYSQL_USER
MYSQL_PASSWORD
MYSQL_ROOT_PASSWORD
PMA_ABSOLUTE_URI
```

## docker-compose.yml services
### db
- Image: `mysql:latest` (major upgrades must go through the previous LTS first, e.g. 9.6 → 9.7 → 26.x)
- Ports: `127.0.0.9:3307:3306`
- Volume: `db_data` (database persistence)

### wordpress
- Custom image built from `docker/wordpress`
- Depends on `db`
- Mounts plugin from `backend/blueberry-rest-api` into
  `/var/www/html/wp-content/plugins/blueberry-rest-api`
- Mounts `wp_data` for WordPress files

### nginx
- Image: `nginx:latest`
- Ports: `9080` (HTTP), `9443` (HTTPS)
- Uses config in `docker/nginx/wordpress.conf`
- Mounts TLS certs from `docker/nginx/certs`

### phpmyadmin (optional)
- Custom image built from `docker/phpmyadmin`
- Port: `9081:80`
- Connects to MySQL container

### flutter (optional)
- Custom image built from `docker/flutter`
- Mounts `frontend/` into `/workspace`
- Runs `sleep infinity` so you can exec into it

## Volumes
- `db_data`: MySQL data
- `wp_data`: WordPress files/uploads

## Running locally
```
docker compose up
```
Then complete WordPress installation at:
- http://localhost:9080
- https://localhost:9443
- https://local.takovoberry.com (via the shared reverse proxy in `~/Desktop/reverse-proxy`,
  which terminates TLS with an mkcert cert and forwards to `127.0.0.1:9443`)

`WP_HOME` in `.env` sets the public URL WordPress uses (`https://local.takovoberry.com` locally,
`https://takovoberry.blazingsun.space` in prod). Hosts entry: `192.168.0.109 local.takovoberry.com`.

Activate the **Blueberry REST API** plugin.

## Notes
- SMTP and JWT settings are configured in WordPress admin
  under **Blueberry > Configurations**.
- The plugin is mounted as a volume, so code edits apply immediately.
