# Production GitHub Actions / GHCR configuration

Repositories (kept separate): `Canon1609/FE_QL_Kho_Tieu_Doan` and `Canon1609/BE_QL_Kho_Tieu_Doan`.

## Actions repository variables (both repositories)
- `PRODUCTION_DEPLOY_ENABLED`: keep `false` while publishing images only. The workflow build/publish steps run independently; only the SSH deploy step is gated by this variable.
- `PRODUCTION_VPS_KNOWN_HOSTS`: verified production SSH host key for `180.93.111.46` (port 22), established via trusted SSH host-key verification. Do not discover it dynamically in Actions.
- FE repository only: `VITE_GOOGLE_CLIENT_ID`, the existing public OAuth client ID used to build the frontend. Do not put it in a private-key/password secret or commit a local `.env`.

## Actions repository secrets (both repositories)
- `PRODUCTION_VPS_HOST`: `180.93.111.46`
- `PRODUCTION_VPS_USER`: `d5deploy` (never `root`)
- `PRODUCTION_VPS_SSH_KEY`: dedicated Actions deploy private key; never commit or print it.

## GHCR publishing and VPS pull
Each workflow uses its repository `GITHUB_TOKEN` with `packages: write` to publish its matching image to `ghcr.io/canon1609/fe_ql_kho_tieu_doan` or `ghcr.io/canon1609/be_ql_kho_tieu_doan`, tagged with the commit SHA. The build output digest is passed to the deploy gate only when `PRODUCTION_DEPLOY_ENABLED == 'true'`. Thus merge to `main` builds and publishes while the flag is false; deployment is skipped. In repository Actions settings, allow workflows to create/write packages and ensure each GHCR package is associated with the correct repository.

If a package is private, configure VPS pull access separately using a dedicated GitHub classic PAT with only `read:packages` (plus SSO authorization if the owner requires it). Log in on VPS via `docker login ghcr.io --username <GitHub-user> --password-stdin`; do not store that PAT in source, Actions variables/secrets, chat, or shell history. Do not enable production deploy until a real digest has passed pull, controlled deploy, health check, rollback, and data-preservation verification.

No staging workflow or staging credentials are configured by these production workflows.
