.PHONY: build run
.DEFAULT_GOAL: build

build:
	@docker image build -t cf-access-jwt-proxy .

run: build
	@docker run --rm -p 8080:8080 \
		-e CF_ACCESS_TEAM_DOMAIN=https://example.cloudflareaccess.com \
		-e CF_ACCESS_AUD=changeme \
		-e UPSTREAM=example.com:80 \
		cf-access-jwt-proxy
