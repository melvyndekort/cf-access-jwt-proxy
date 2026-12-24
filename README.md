# cf-access-jwt-proxy

A tiny, single-binary reverse proxy that cryptographically verifies a
[Cloudflare Access](https://developers.cloudflare.com/cloudflare-one/) JWT
(`Cf-Access-Jwt-Assertion`) before forwarding a request to your origin.

## Why

Cloudflare Access protects the edge, but your origin is often still reachable
directly — by IP, from another container on the same Docker network, through a
misrouted tunnel. If the origin (or something in front of it) only checks for
the *presence* of an identity header rather than verifying the Access JWT's
signature, anyone who can reach the origin directly can forge that header and
bypass Access entirely. Cloudflare's own docs recommend validating the JWT at
the origin for exactly this reason — this is a small, reusable implementation
of that recommendation.

## How

This is [Caddy](https://caddyserver.com/) built with the
[`caddy-jwt`](https://github.com/ggicci/caddy-jwt) module via
[`xcaddy`](https://github.com/caddyserver/xcaddy). One static Go binary does
both jobs — JWT verification against your team's JWKS endpoint, and
reverse-proxying to the real origin — so there's no separate
sidecar/`auth_request` hop and no interpreted-language runtime. Idle memory is
tens of megabytes. There is no application code to maintain here: the
`Dockerfile` is the official multi-stage `xcaddy build` recipe, and the
`Caddyfile` is the only thing that changes between deployments (via
environment variables).

On a successful verification, the `Cf-Access-Authenticated-User-Email` header
(or whatever header name you configure) sent to the upstream is **replaced**
with the value from the verified JWT's `email` claim — any value a client
sent on the wire is discarded, not merged.

## Configuration (environment variables)

| Variable | Required | Default | Meaning |
|---|---|---|---|
| `CF_ACCESS_TEAM_DOMAIN` | yes | | Your team domain, e.g. `https://example.cloudflareaccess.com` |
| `CF_ACCESS_AUD` | yes | | The Application Audience (AUD) tag of the Access application (Zero Trust → Access → Applications → Overview) |
| `UPSTREAM` | yes | | Where to proxy verified requests, e.g. `snappymail:8888` |
| `LISTEN_PORT` | no | `8080` | Port Caddy listens on |
| `EMAIL_HEADER_NAME` | no | `Cf-Access-Authenticated-User-Email` | Header name the verified email claim is written to for the upstream |

`GET /healthz` always returns `200 ok` with no auth required, for container
health checks / monitoring.

`GET /upstream-health` is forwarded to `UPSTREAM` with **no JWT check and no
identity header set** — it exists so a monitoring tool can confirm the real
origin is alive without needing network access to it directly, and without
granting any identity (an unauthenticated hit just gets whatever the origin
itself serves to an anonymous visitor, e.g. a login page). Only expose this
proxy on a network where that's an acceptable trade-off for your origin.

## Usage

```
docker run --rm -p 8080:8080 \
  -e CF_ACCESS_TEAM_DOMAIN=https://example.cloudflareaccess.com \
  -e CF_ACCESS_AUD=0123...abcd \
  -e UPSTREAM=my-app:8888 \
  ghcr.io/melvyndekort/cf-access-jwt-proxy:latest
```

Put this in front of any origin that is reachable on the same Docker network
as other, less-trusted containers, and point your tunnel/ingress at this
proxy instead of the origin directly. Make sure the origin itself is **not**
otherwise reachable except through this proxy — JWT verification alone is of
limited use if the origin can still be reached by a path that skips it.

## Development

```
make build   # build the image locally
make run     # run it with placeholder env vars
```
