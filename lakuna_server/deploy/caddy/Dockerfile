# Caddy dengan modul batas laju (rate limit) untuk endpoint aktivasi,
# kode pasang, dan login (F2-01 tahap 5), plus build web Flutter di
# /srv/app (F2-02 tahap 4).
#
# Folder `web/` di sebelah berkas ini berisi hasil
#   flutter build web --release --no-web-resources-cdn --base-href /app/
# (rilis: dari aset Lakuna-<versi>-web.zip; build sendiri: lihat
# docs/server/vps.md).
FROM caddy:2.10-builder AS builder
RUN xcaddy build --with github.com/mholt/caddy-ratelimit

FROM caddy:2.10
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
COPY web/ /srv/app/
RUN test -f /srv/app/index.html && test -f /srv/app/main.dart.js
