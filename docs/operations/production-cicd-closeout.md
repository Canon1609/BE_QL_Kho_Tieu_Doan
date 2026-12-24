# Production CI/CD closeout

## Current production guardrails

- GitHub Actions publishes immutable GHCR images and calls `/usr/local/sbin/d5-production-deploy-gate` only when repository variable `PRODUCTION_DEPLOY_ENABLED` is `true`.
- The production gate deploys one application service with Compose `--no-deps`; it snapshots the database container identity and confirms the named volume `d5-barracks-mysql-data` remains mounted. It rolls back the application image on failed health checks.
- The production Compose topology keeps MySQL and frontend on `d5-barracks_internal` and attaches backend to both that internal network and `d5-barracks_outbound`.
- Production proxy systemd service is `d5-production-proxy.service`; it keeps a loopback-only proxy to frontend port 18082. Public TLS terminates at host Nginx.

## Triggering / verifying deployments

Workflows currently trigger on pushes to `main` (documentation-only changes are ignored); they do not declare `workflow_dispatch`. To run the latest merged `main`, open the relevant repository's Actions tab and use **Re-run all jobs** on the latest successful/failed run for the current `main` commit. If no run exists for that commit, make a normal, reviewed non-documentation code/config merge; do not force-push or fabricate an empty code change. Confirm the deploy step ran (not merely build/publish) and its SSH gate command succeeded.

After each deploy, on the VPS verify container `.Config.Image` is the workflow's `ghcr.io/...@sha256:<digest>`, backend/frontend are healthy, `https://quanlydoanhtraid5.duckdns.org/` and `/api/v1/health` return 200, `d5-production-proxy.service` is active, and database container ID plus mount `d5-barracks-mysql-data:/var/lib/mysql` are unchanged.

## Evidence limits / follow-ups

Do not claim a GitHub Actions deployment succeeded until a run's deploy step is observed. RBAC/cross-unit/IDOR must be exercised with isolated fake data before real-data use; this is separate from CI/CD acceptance. JWT revocation is not confirmed absent an identified token/session and supported revocation mechanism; do not log or reproduce token material.
