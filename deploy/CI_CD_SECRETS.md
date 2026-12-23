# CI/CD configuration (configure only after VPS rehearsal)

Required repository variables: `PRODUCTION_DEPLOY_ENABLED` (must remain false until acceptance), `VPS_KNOWN_HOSTS` (verified SSH host key; do not learn dynamically in workflow).
Required environment secrets: `VPS_HOST`, `VPS_USER`, `VPS_SSH_KEY`. Configure production environment approval/reviewers in GitHub. GHCR uses per-run `GITHUB_TOKEN`; no long-lived registry token required.
VPS-only protected files/values (never GitHub source): DB credentials, JWT secret, age identity and recipient, approved backup destination, environment file, notification endpoint/credential. Configure after VPS access is authorized.

Deploy scripts expect `/opt/d5-barracks/deploy/compose.prod.yaml` with immutable service image references. Do not enable until these image pins, shared lock, remote scripts, health checks, rollback procedure, and migration/backup rehearsal have been validated. `PRODUCTION_DEPLOY_ENABLED` is opt-in and production environment approval is mandatory.
