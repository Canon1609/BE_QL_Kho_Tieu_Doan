# Docker local runbook (D5)

## Scope / known constraints
The app is React 19 + Vite 8, Express 5 on Node.js, Sequelize 6 and MySQL 8. Compose project is fixed to `d5-barracks`; MySQL storage is the explicitly named volume `d5-barracks-mysql-data`. API is `/api/v1` through Nginx. No upload storage mechanism was found in the backend source scan. The existing environment files are intentionally not copied into images or changed.

The current Docker setup is for a fresh, explicitly provisioned MySQL instance only. Do not attach an existing database or initialize a volume until its version, location, backup and restore have been confirmed. `MYSQL_*` initialization variables apply only to an empty data directory. Never use `down -v`.

## Configure and start
Install Docker Engine/Desktop with Compose v2. Copy `deploy/.env.example` to `deploy/.env`, set distinct strong random DB and JWT credentials (never commit it), then run from repository root:

```sh
docker compose --env-file deploy/.env up --build -d
docker compose --env-file deploy/.env ps
```

Open `http://localhost:8080`; API health is `http://localhost:8080/api/v1/health`. This initial setup intentionally does not run migrations or seeders. Apply reviewed migrations explicitly after verifying the target DB and taking a backup. Seeds are never automatic.

Development (hot reload): `docker compose --env-file deploy/.env -f compose.yaml -f compose.dev.yaml up --build`. Open `http://localhost:5173` (Vite proxy sends `/api` to backend). Stop without deleting data: `docker compose --env-file deploy/.env down`.

Production-like local: base Compose builds production images and does not mount source. The `compose.prod.yaml` overlay is currently a placeholder; registry image pinning belongs to the later, approved CI/CD stage. This configuration has not been Docker-validated because the current environment has no Docker CLI/engine.

## Persistence / backup
Production uses fixed Compose project `d5-barracks` and external volume `d5-barracks-mysql-data`. Ordinary updates run `scripts/deploy-app-only.sh`, fail closed if the existing volume or DB container identity is absent, and update only backend/frontend. Never create an empty DB fallback. Initial production DB initialization requires separate explicit authorization. Recreate/rebuild app containers without `-v` to retain data.

Migrations require schema compatibility review, encrypted verified backup first, exclusive deployment lock, pending Sequelize migrations only, and stop-on-failure. No destructive SQL, reset, test seeding, force/alter sync, or automatic production restore. Rollback app code only if schema-compatible.

Official backup cadence is monthly at 02:00 on the first day (`Asia/Ho_Chi_Minh`), retain six; also back up before migrations/schema changes. FE/BE-only updates do not require backup. Prepared scripts: `scripts/backup-mysql.sh`, `scripts/restore-mysql.sh`, `scripts/install-backup-cron.sh`. They are not activated; no VPS upload occurred. Configure approved encrypted off-VPS storage, age keys, checksum/decrypt verification and failure alerts before use. Monthly cadence risks nearly one month of data loss if VPS fails between backups.

For isolated test backup/restore, provision a separate test service/volume; never restore over live data:

```sh
docker compose --env-file deploy/.env exec -T db sh -c 'exec mysqldump -u root -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --triggers "$MYSQL_DATABASE"' > backup.sql
docker compose --env-file deploy/.env exec -T db sh -c 'exec mysql -u root -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE"' < backup.sql
```

Protect backup files as sensitive data. Validate a restore only against a separate test database/volume, which is not provisioned by this setup.

## Domain / later deployment
Nginx accepts any host (`server_name _`), so domain changes do not change volume identity. No DNS or TLS is configured. Configure TLS, trusted proxy behavior, CORS allowlist/cookies and domain-specific settings only after reviewing auth behavior. API currently uses `/api/v1`; Nginx forwards `/api/` unchanged. Google Identity is an external browser dependency; no email, Redis, job queue or file upload dependency was found in the scan.

## Rate limiting and reverse proxy
Rate limits are configurable through the `RATE_*` variables listed in `Back-end/.env.example`; defaults are 600 API requests/minute/IP, 300 authenticated requests/minute/user, 60 login attempts/15 minutes/IP, 10 failed attempts/15 minutes for each IP+account and account, plus an independent IP failure cap. Recovery is 5/15 minutes; export is 20/minute/user. Health has a separate 120/minute/IP limiter and does not consume the global API bucket. Login success is excluded from failed-attempt buckets. Each 429 returns `Retry-After`.

The default in-memory limiter stores are suitable only for one backend process and reset on process restart. For multiple replicas, configure a shared, authenticated Redis-compatible store with TLS/network isolation and bounded TTL; do not rely on per-replica memory counters. Configure `TRUST_PROXY` only for a controlled immediate reverse-proxy hop (e.g. `loopback` for the local Compose Nginx) and ensure Nginx overwrites `X-Forwarded-For` from its socket peer. Never trust arbitrary client-supplied forwarded addresses.

## Phase 2 security gate
This repository snapshot is not approved for production deployment while the Backend runtime dependency audit has unresolved High/Moderate findings or the checklist at `docs/security/PRODUCTION_SECURITY_CHECKLIST.md` is incomplete. Review `SECURITY.md` and the evidence/limitations in `docs/security/` before any later CI/CD or deployment phase.

## Environment variables
`DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_ROOT_PASSWORD`, `JWT_SECRET` (32+ random characters), optional `JWT_EXPIRES_IN`, optional `GOOGLE_CLIENT_ID`, `HTTP_PORT`, `TRUST_PROXY`, and the validated `RATE_*` controls. Do not use example values outside a disposable local environment.
