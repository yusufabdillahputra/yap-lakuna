# Buku Panduan Teknis Lakuna

Buku panduan untuk pembaca teknis pemula: memakai aplikasi Lakuna secara
ringkas dan memasang server sendiri di VPS (contoh IDCloudhost dan
Hostinger), dari membuat VPS sampai backup, pembaruan, dan pemecahan
masalah.

| Berkas | Isi |
| --- | --- |
| [`Buku-Panduan-Lakuna-v0.172.0.pdf`](Buku-Panduan-Lakuna-v0.172.0.pdf) | Versi cetak / baca (disarankan) |
| [`Buku-Panduan-Lakuna-v0.172.0.docx`](Buku-Panduan-Lakuna-v0.172.0.docx) | Versi Word untuk disunting. Saat dibuka, Word menawarkan memperbarui daftar isi; pilih *Yes* |
| [`buku-panduan-lakuna.md`](buku-panduan-lakuna.md) | Sumber isi buku (Markdown pandoc) |
| `gambar/` | Diagram (SVG) dan tangkapan layar dari Panduan di aplikasi |
| `alat/` | Skrip build: `build.py`, `render.cjs` (Playwright), `gaya.css`, `docx.lua` |

## Membangun ulang

Butuh pandoc 3, Node + Playwright (Chromium), dan Python dengan `pypdf`,
`pdfplumber`, `python-docx`. Dari akar repo:

```bash
python3 docs/panduan/alat/build.py
```

Nomor versi di nama berkas diambil dari baris `versi:` di kepala
`buku-panduan-lakuna.md`. Saat paket deploy atau alur aplikasi berubah,
perbarui sumber Markdown bersama `docs/server/vps.md`, lalu bangun ulang.
