#!/bin/sh
# Tes Caddyfile (F2-02 aturan 25–26): web di /app/, API tetap ke server,
# CORS situs media. Butuh Docker dan curl.
#   sh lakuna_server/deploy/test/caddy_web_test.sh
# CADDY_IMAGE=<image> memakai image yang sudah ada (mis. hasil CI);
# tanpa itu image dibangun dari deploy/caddy dengan build web tiruan.
set -u
here=$(cd "$(dirname "$0")" && pwd)
deploy="$here/.."
work=$(mktemp -d)
id="lakuna-caddy-test-$$"
cleanup() {
  docker rm -f "$id-caddy" "$id-up" >/dev/null 2>&1
  docker network rm "$id" >/dev/null 2>&1
  rm -rf "$work"
}
trap cleanup EXIT
fails=0
check() { if eval "$2"; then echo "ok   $1"; else echo "GAGAL $1"; fails=$((fails + 1)); fi; }

image=${CADDY_IMAGE:-}
if [ -z "$image" ]; then
  image="lakuna-caddy:test"
  cp -R "$deploy/caddy" "$work/ctx"
  rm -rf "$work/ctx/web"
  mkdir -p "$work/ctx/web/assets"
  printf '<!doctype html><title>Lakuna web</title>\n' > "$work/ctx/web/index.html"
  printf 'console.log(1)\n' > "$work/ctx/web/main.dart.js"
  printf 'aset\n' > "$work/ctx/web/assets/a.txt"
  docker build -q -t "$image" "$work/ctx" >/dev/null || { echo "GAGAL build image"; exit 1; }
fi

# Hulu tiruan: server Lakuna (8080) dan object storage (8333).
cat > "$work/up.Caddyfile" <<'EOF'
:8080 {
	respond "server {method} {path}"
}
:8333 {
	header Access-Control-Allow-Origin "*"
	respond "s3 {method} {path}"
}
EOF
docker network create "$id" >/dev/null
docker run -d --name "$id-up" --network "$id" --network-alias server --network-alias s3 \
  -v "$work/up.Caddyfile:/etc/caddy/Caddyfile:ro" "$image" >/dev/null
docker run -d --name "$id-caddy" --network "$id" -p 127.0.0.1::80 \
  -e LAKUNA_DOMAIN=localhost -e LAKUNA_SCHEME=http -e ACME_EMAIL=uji@contoh.id \
  -e MEDIA_DOMAIN=http://media.localhost -e AUTH_RATE_LIMIT=5 \
  -v "$deploy/Caddyfile:/etc/caddy/Caddyfile:ro" "$image" >/dev/null
port=$(docker port "$id-caddy" 80/tcp | head -n1 | sed 's/.*://')
base="http://127.0.0.1:$port"
for _ in $(seq 1 30); do
  curl -sf -o /dev/null -H 'Host: localhost' "$base/readyz" && break
  sleep 1
done

get() { # $1 = host, $2 = path, sisanya opsi curl; keluaran: header + isi
  h=$1; p=$2; shift 2
  curl -s -D - -H "Host: $h" "$@" "$base$p"
}
code() { printf '%s\n' "$1" | head -n1 | awk '{print $2}'; }
hdr() { printf '%s\n' "$1" | tr -d '\r' | grep -i "^$2:" | head -n1 | cut -d' ' -f2-; }

r=$(get localhost /)
check "/ dialihkan ke /app/" '[ "$(code "$r")" -ge 300 ] && [ "$(code "$r")" -lt 400 ] && [ "$(hdr "$r" Location)" = /app/ ]'
r=$(get localhost /app)
check "/app dialihkan ke /app/" '[ "$(code "$r")" -ge 300 ] && [ "$(code "$r")" -lt 400 ] && [ "$(hdr "$r" Location)" = /app/ ]'
r=$(get localhost /app/)
check "/app/ menyajikan index.html" 'printf "%s" "$r" | grep -q "Lakuna web"'
check "index.html tanpa cache" 'hdr "$r" Cache-Control | grep -q no-cache'
check "tanpa COEP" '[ -z "$(hdr "$r" Cross-Origin-Embedder-Policy)" ]'
check "tanpa COOP" '[ -z "$(hdr "$r" Cross-Origin-Opener-Policy)" ]'
r=$(get localhost /app/produk/123)
check "rute SPA /app/produk/123 = index.html" '[ "$(code "$r")" = 200 ] && printf "%s" "$r" | grep -q "Lakuna web"'
r=$(get localhost /app/main.dart.js)
check "aset /app/main.dart.js" '[ "$(code "$r")" = 200 ] && printf "%s" "$r" | grep -q "console.log"'
check "aset web juga divalidasi ulang (no-cache)" 'hdr "$r" Cache-Control | grep -q no-cache'
r=$(get localhost /app/assets/a.txt)
check "aset /app/assets/a.txt" 'printf "%s" "$r" | grep -q "^aset"'
r=$(get localhost /sync/status -X POST)
check "/sync/status tetap ke server" 'printf "%s" "$r" | grep -q "server POST /sync/status"'
r=$(get localhost /readyz)
check "/readyz tetap ke server" 'printf "%s" "$r" | grep -q "server GET /readyz"'
r=$(get localhost /webAccess/signIn -X POST)
check "/webAccess ke server" 'printf "%s" "$r" | grep -q "server POST /webAccess/signIn"'

r=$(get media.localhost /lakuna-media/a.webp -X OPTIONS \
  -H 'Origin: http://localhost' -H 'Access-Control-Request-Method: PUT' \
  -H 'Access-Control-Request-Headers: content-type')
check "preflight media dijawab 2xx" '[ "$(code "$r")" -ge 200 ] && [ "$(code "$r")" -lt 300 ]'
check "preflight: Allow-Origin domain utama" '[ "$(hdr "$r" Access-Control-Allow-Origin)" = http://localhost ]'
check "preflight: metode GET dan PUT" 'hdr "$r" Access-Control-Allow-Methods | grep -q GET && hdr "$r" Access-Control-Allow-Methods | grep -q PUT'
check "preflight: header Content-Type" 'hdr "$r" Access-Control-Allow-Headers | grep -qi content-type'
check "preflight tidak diteruskan ke s3" '! printf "%s" "$r" | grep -q "^s3 "'
r=$(get media.localhost /lakuna-media/a.webp -H 'Origin: http://localhost')
check "GET media diteruskan ke s3" 'printf "%s" "$r" | grep -q "s3 GET /lakuna-media/a.webp"'
check "GET media: satu Allow-Origin domain utama" '[ "$(printf "%s\n" "$r" | grep -ci "^access-control-allow-origin:")" = 1 ] && [ "$(hdr "$r" Access-Control-Allow-Origin)" = http://localhost ]'

# Batas laju zona auth (AUTH_RATE_LIMIT=5 per menit; satu permintaan
# /webAccess sudah terkirim di atas): permintaan ke-6 dan seterusnya 429.
last=
for _ in 1 2 3 4 5 6; do
  last=$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'Host: localhost' "$base/totp/status")
done
check "zona auth: /totp dibatasi (429)" '[ "$last" = 429 ]'
r=$(get localhost /sync/status -X POST)
check "zona auth tidak membatasi /sync" '[ "$(code "$r")" = 200 ]'
r=$(get localhost /app/)
check "zona auth tidak membatasi /app/" '[ "$(code "$r")" = 200 ]'

if [ "$fails" -ne 0 ]; then
  echo "$fails tes gagal"
  docker logs "$id-caddy" 2>&1 | tail -n 20
  exit 1
fi
echo "Semua tes Caddy lulus"
