#!/bin/sh
set -eu
mkdir -p /tmp/lists /etc/app/feed
for f in /etc/app/seeds/jp.yaml /etc/app/seeds/kr.yaml /etc/app/seeds/us.yaml; do
  b=$(basename "$f")
  [ -f "/tmp/lists/$b" ] || cp "$f" "/tmp/lists/$b"
done
PORT="${PORT:-8080}"
sed "s/__UUID__/${APP_UUID}/g" /etc/app/core.yaml.tmpl > /tmp/core.yaml
sed -e "s/__TOKEN__/${APP_TOKEN}/g" -e "s/__PORT__/${PORT}/g" /etc/app/edge.conf.tmpl > /tmp/edge.conf
DOMAIN="${APP_DOMAIN:-${RAILWAY_PUBLIC_DOMAIN:-${RENDER_EXTERNAL_HOSTNAME:-localhost}}}"
{
  for cc in jp kr us; do
    CC=$(printf %s "$cc" | tr a-z A-Z)
    printf 'vless://%s@%s:443?encryption=none&security=tls&sni=%s&fp=chrome&type=ws&host=%s&path=%%2Fch%%2F%s#%s-Home\n' "$APP_UUID" "$DOMAIN" "$DOMAIN" "$DOMAIN" "$cc" "$CC"
  done
} | base64 | tr -d '\n' > /etc/app/feed/list.txt
GOMEMLIMIT=280MiB /usr/local/bin/core -d /tmp -f /tmp/core.yaml &
GOMEMLIMIT=48MiB FIRST_REFRESH_DELAY="${FIRST_REFRESH_DELAY:-60}" /usr/local/bin/refresh &
exec env GOMEMLIMIT=64MiB /usr/local/bin/edge run --config /tmp/edge.conf --adapter caddyfile
