# cf-access-jwt-proxy

> For global standards, way-of-workings, and pre-commit checklist, see `~/.claude/CLAUDE.md`

## Role

DevOps/infra tool: a Docker image, no application source code of its own.

## What This Does

Caddy (built with the `ggicci/caddy-jwt` module via `xcaddy`) as a single
static-binary reverse proxy that verifies Cloudflare Access JWTs
(`Cf-Access-Jwt-Assertion`) before forwarding to an upstream, and
re-derives the authenticated-user-email header from the verified claim
rather than trusting whatever a client sent. Configured entirely via
environment variables — see `README.md`.

## Repository Structure

- `Dockerfile` — multi-stage `caddy:2-builder-alpine` → `caddy:2-alpine`, no
  app code to maintain; only the pinned base image tags age
- `Caddyfile` — the only real "config surface", env-var driven
- `Makefile` — `build`, `run`

## Deployment

- Container image: `ghcr.io/melvyndekort/cf-access-jwt-proxy:latest`
- Consumed by `homelab`'s compose stacks (e.g. fronting SnappyMail) — see that
  repo for the actual deployment config (network wiring, real
  `CF_ACCESS_TEAM_DOMAIN`/`CF_ACCESS_AUD`/`UPSTREAM` values)
- No TLS here by design — this proxy sits behind `cloudflared` inside a
  private Docker network, it does not terminate public TLS itself
- `/healthz` is intentionally unauthenticated (no JWT required) so container
  health checks / monitoring can probe liveness without a token

## Related Repositories

- `homelab` — Docker Compose stacks that run this container
