FROM golang:1.25-alpine AS build
WORKDIR /src
COPY refresh/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags="-s -w" -o /refresh .

FROM alpine:3.20
RUN apk add --no-cache ca-certificates curl \
 && curl -fsSL -o /tmp/core.gz https://github.com/MetaCubeX/mihomo/releases/download/v1.19.35/mihomo-linux-amd64-v1.19.35.gz \
 && echo "1230ba33f77f9da3a79583a4ebaacf12c4fb61884a4e9f178e96ced3f685f72a  /tmp/core.gz" | sha256sum -c - \
 && gzip -dc /tmp/core.gz > /usr/local/bin/core \
 && curl -fsSL -o /tmp/edge.tar.gz https://github.com/caddyserver/caddy/releases/download/v2.10.2/caddy_2.10.2_linux_amd64.tar.gz \
 && echo "5c218bc34c9197369263da7e9317a83acdbd80ef45d94dca5eff76e727c67cdd  /tmp/edge.tar.gz" | sha256sum -c - \
 && tar -xzf /tmp/edge.tar.gz -C /tmp caddy && cp /tmp/caddy /usr/local/bin/edge \
 && rm -f /tmp/core.gz /tmp/edge.tar.gz /tmp/caddy \
 && chmod +x /usr/local/bin/core /usr/local/bin/edge
COPY --from=build /refresh /usr/local/bin/refresh
COPY app/ /etc/app/
COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh /usr/local/bin/refresh && mkdir -p /etc/app/feed
EXPOSE 8080
CMD ["/bin/sh", "/usr/local/bin/start.sh"]
