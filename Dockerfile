FROM caddy:2-builder-alpine AS builder

RUN xcaddy build --with github.com/ggicci/caddy-jwt


FROM caddy:2-alpine

LABEL org.opencontainers.image.source=https://github.com/melvyndekort/cf-access-jwt-proxy

COPY --from=builder /usr/bin/caddy /usr/bin/caddy
COPY Caddyfile /etc/caddy/Caddyfile
