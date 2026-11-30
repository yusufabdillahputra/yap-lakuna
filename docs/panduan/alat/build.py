#!/usr/bin/env python3
"""Membangun Buku Panduan Teknis Lakuna (PDF + DOCX) dari buku-panduan-lakuna.md.

Butuh: pandoc 3, Node + Playwright (Chromium), Python pypdf + pdfplumber + python-docx.
Jalankan dari akar repo:  python3 docs/panduan/alat/build.py
Hasil: docs/panduan/Buku-Panduan-Lakuna-v<versi>.pdf dan .docx
"""
import html
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import logging

import pdfplumber

logging.getLogger('pdfminer').setLevel(logging.ERROR)
from pypdf import PdfReader, PdfWriter

ALAT = Path(__file__).resolve().parent
PANDUAN = ALAT.parent
REPO = PANDUAN.parent.parent
SUMBER = PANDUAN / "buku-panduan-lakuna.md"
FONT_DIR = REPO / "lakuna_flutter/assets/fonts"
IKON = REPO / "docs/rilis/aset/ikon-512.png"


def versi() -> str:
    m = re.search(r'versi: "Untuk Lakuna v([0-9.]+)"', SUMBER.read_text())
    return m.group(1)


def jalankan(*args, cwd=None):
    env = dict(os.environ, FONT_DIR=FONT_DIR.as_uri())
    subprocess.run(list(map(str, args)), check=True, cwd=cwd, env=env)


def render_png(tmp: Path) -> Path:
    keluar = tmp / "png"
    keluar.mkdir()
    for svg in sorted((PANDUAN / "gambar").glob("*.svg")):
        jalankan("node", ALAT / "render.cjs", "png", svg, keluar / (svg.stem + ".png"), 2000)
    for jpg in (PANDUAN / "gambar").glob("*.jpg"):
        shutil.copy(jpg, keluar / jpg.name)
    return keluar


def judul_bersih(teks: str) -> str:
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", "", teks))).strip()


def build_pdf(tmp: Path, v: str, keluar_pdf: Path):
    css = (ALAT / "gaya.css").read_text().replace("FONT_DIR", FONT_DIR.as_uri())
    (tmp / "gaya.css").write_text(css)
    isi_html = tmp / "isi.html"
    jalankan(
        "pandoc", SUMBER, "-f", "markdown", "-t", "html5", "-s", "--no-highlight",
        "--metadata", "pagetitle=Buku Panduan Teknis Lakuna",
        "-c", tmp / "gaya.css", "-o", isi_html, cwd=PANDUAN,
    )
    teks = isi_html.read_text()
    teks = re.sub(r"<header id=\"title-block-header\">.*?</header>", "", teks, flags=re.S)
    # Gambar relatif terhadap folder panduan.
    teks = teks.replace('src="gambar/', f'src="{(PANDUAN / "gambar").as_uri()}/')
    isi_html.write_text(teks)

    # Daftar isi dari judul h1/h2.
    judul = []
    for m in re.finditer(r"<h([12])([^>]*)>(.*?)</h\1>", teks, flags=re.S):
        level, attr, isi = int(m.group(1)), m.group(2), judul_bersih(m.group(3))
        judul.append((level, "bagian" in attr, isi))

    kaki = f"Buku Panduan Teknis Lakuna · v{v}"
    isi_pdf = tmp / "isi.pdf"
    jalankan("node", ALAT / "render.cjs", "pdf", isi_html, isi_pdf, kaki)

    # Cari halaman setiap judul, berurutan.
    with pdfplumber.open(isi_pdf) as pdf:
        halaman = [re.sub(r"\s+", " ", p.extract_text() or "") for p in pdf.pages]
    nomor = []
    mulai = 0
    for level, _bagian, isi in judul:
        kunci = isi[:40]
        ketemu = None
        for i in range(mulai, len(halaman)):
            if kunci in halaman[i]:
                ketemu = i
                break
        if ketemu is None:
            print(f"peringatan: judul tidak ditemukan di PDF: {isi!r}", file=sys.stderr)
            nomor.append(None)
            continue
        nomor.append(ketemu)
        mulai = ketemu

    # Sampul + daftar isi.
    baris = []
    for (level, bagian, isi), hal in zip(judul, nomor):
        kelas = "bagian" if bagian else f"l{level}"
        hal_teks = "" if bagian or hal is None else str(hal + 1)
        baris.append(
            f'<li class="{kelas}"><span class="isi">{html.escape(isi)}</span>'
            f'{"" if bagian else "<span class=\"titik\"></span>"}<span class="hal">{hal_teks}</span></li>'
        )
    depan = f"""<!doctype html><html lang="id"><head><meta charset="utf-8">
<link rel="stylesheet" href="{(tmp / 'gaya.css').as_uri()}">
<style>@page {{ size: A4; margin: 18mm 0 16mm; }} @page :first {{ margin: 0; }} .daftar-isi {{ padding-top: 2mm; }}</style></head><body>
<section class="sampul">
  <div class="merek"><img src="{IKON.as_uri()}" alt="">Lakuna</div>
  <h1>Buku Panduan Teknis Lakuna</h1>
  <div class="sub">Memakai aplikasi kasir dan memasang server sendiri di VPS, dengan contoh IDCloudhost dan Hostinger</div>
  <div class="label">Untuk Lakuna v{v}</div>
  <div class="bawah"><span>Aplikasi kasir offline-first untuk UMKM Indonesia</span><span>November 2026</span></div>
</section>
<section class="daftar-isi"><h1>Daftar isi</h1><ul>{''.join(baris)}</ul></section>
</body></html>"""
    depan_html = tmp / "depan.html"
    depan_html.write_text(depan)
    depan_pdf = tmp / "depan.pdf"
    jalankan("node", ALAT / "render.cjs", "pdf", depan_html, depan_pdf)

    # Gabung + bookmark.
    w = PdfWriter()
    d = PdfReader(depan_pdf)
    b = PdfReader(isi_pdf)
    for p in d.pages:
        w.add_page(p)
    geser = len(d.pages)
    for p in b.pages:
        w.add_page(p)
    induk = None
    for (level, bagian, isi), hal in zip(judul, nomor):
        if hal is None:
            continue
        if level == 1:
            induk = w.add_outline_item(isi, hal + geser)
        else:
            w.add_outline_item(isi, hal + geser, parent=induk)
    w.add_metadata({"/Title": "Buku Panduan Teknis Lakuna", "/Author": "Tim Lakuna",
                    "/Subject": f"Penggunaan aplikasi dan setup server VPS, Lakuna v{v}"})
    w.page_mode = "/UseOutlines"
    with open(keluar_pdf, "wb") as f:
        w.write(f)
    print(f"PDF: {keluar_pdf} ({len(w.pages)} halaman)")


def reference_docx(tmp: Path) -> Path:
    from docx import Document
    from docx.enum.text import WD_BREAK  # noqa: F401
    from docx.oxml import OxmlElement
    from docx.oxml.ns import qn
    from docx.shared import Pt, RGBColor, Mm

    ref = tmp / "ref.docx"
    subprocess.run(["pandoc", "-o", str(ref), "--print-default-data-file", "reference.docx"], check=True)
    doc = Document(ref)
    for s in doc.sections:
        s.page_width, s.page_height = Mm(210), Mm(297)
        s.left_margin = s.right_margin = Mm(20)
        s.top_margin, s.bottom_margin = Mm(20), Mm(20)
    st = doc.styles
    from docx.enum.style import WD_STYLE_TYPE

    def gaya(nama):
        for x in st:
            if x.name == nama:
                return x
        raise KeyError(nama)

    if "Source Code" not in [x.name for x in st]:
        sc = st.add_style("Source Code", WD_STYLE_TYPE.PARAGRAPH)
        sc.base_style = gaya("Normal")
        sc.paragraph_format.space_after = Pt(6)
        sc.paragraph_format.keep_together = True
    sky = RGBColor(0x00, 0x69, 0xA8)

    def font(style, nama="Arial", ukuran=None, warna=None, tebal=None):
        style.font.name = nama
        rpr = style.element.get_or_add_rPr()
        rfonts = rpr.find(qn("w:rFonts"))
        if rfonts is None:
            rfonts = OxmlElement("w:rFonts")
            rpr.append(rfonts)
        for a in ("w:ascii", "w:hAnsi", "w:cs", "w:eastAsia"):
            rfonts.set(qn(a), nama)
        for a in ("w:asciiTheme", "w:hAnsiTheme", "w:cstheme", "w:eastAsiaTheme"):
            if rfonts.get(qn(a)) is not None:
                del rfonts.attrib[qn(a)]
        if ukuran:
            style.font.size = Pt(ukuran)
        if warna is not None:
            style.font.color.rgb = warna
        if tebal is not None:
            style.font.bold = tebal

    for nama in ("Normal", "Body Text", "First Paragraph", "Compact"):
        if nama in [s.name for s in st]:
            font(gaya(nama), ukuran=10.5)
            gaya(nama).paragraph_format.space_after = Pt(5)
    font(gaya("Title"), ukuran=26, warna=sky, tebal=True)
    font(gaya("Subtitle"), ukuran=14, warna=RGBColor(0x52, 0x52, 0x5B))
    font(gaya("Heading 1"), ukuran=18, warna=RGBColor(0x18, 0x18, 0x1B), tebal=True)
    font(gaya("Heading 2"), ukuran=13, warna=sky, tebal=True)
    font(gaya("Heading 3"), ukuran=11.5, warna=RGBColor(0x18, 0x18, 0x1B), tebal=True)
    for h in ("Heading 1", "Heading 2", "Heading 3"):
        gaya(h).paragraph_format.keep_with_next = True
        gaya(h).paragraph_format.space_before = Pt(14 if h == "Heading 1" else 10)
        gaya(h).paragraph_format.space_after = Pt(6)
    if "Source Code" in [s.name for s in st]:
        font(gaya("Source Code"), nama="Consolas", ukuran=8.5)
    for nama in ("Caption", "Image Caption", "Table Caption"):
        if nama in [s.name for s in st]:
            font(gaya(nama), ukuran=9, warna=RGBColor(0x52, 0x52, 0x5B))

    def shd(style, isi, garis):
        ppr = style.element.get_or_add_pPr()
        s = OxmlElement("w:shd")
        s.set(qn("w:val"), "clear")
        s.set(qn("w:color"), "auto")
        s.set(qn("w:fill"), isi)
        bdr = OxmlElement("w:pBdr")
        kiri = OxmlElement("w:left")
        kiri.set(qn("w:val"), "single")
        kiri.set(qn("w:sz"), "24")
        kiri.set(qn("w:space"), "8")
        kiri.set(qn("w:color"), garis)
        bdr.append(kiri)
        ppr.append(bdr)
        ppr.append(s)

    for nama, isi, garis in (("Catatan", "F0F9FF", "0069A8"), ("Peringatan", "FFFBEB", "D97706"),
                             ("Belum tersedia", "F4F4F5", "71717A")):
        s = st.add_style(nama, WD_STYLE_TYPE.PARAGRAPH)
        s.base_style = gaya("Body Text")
        font(s, ukuran=10)
        s.paragraph_format.left_indent = Mm(3)
        s.paragraph_format.space_after = Pt(6)
        shd(s, isi, garis)
    s = st.add_style("Contoh keluaran", WD_STYLE_TYPE.PARAGRAPH)
    s.base_style = gaya("Source Code") if "Source Code" in [x.name for x in st] else gaya("Normal")
    font(s, nama="Consolas", ukuran=8.5)
    shd(s, "F4F4F5", "A1A1AA")
    if "Source Code" in [x.name for x in st]:
        shd(gaya("Source Code"), "F4F4F5", "0069A8")
    doc.save(ref)
    return ref


def build_docx(tmp: Path, png: Path, v: str, keluar_docx: Path):
    ref = reference_docx(tmp)
    lua = tmp / "docx.lua"
    lua.write_text((ALAT / "docx.lua").read_text().replace("PNG_DIR", str(png)))
    sumber = SUMBER.read_text().replace(
        'subtitle: "', f'subtitle: "'
    )
    tmp_md = tmp / "buku.md"
    tmp_md.write_text(sumber)
    jalankan(
        "pandoc", tmp_md, "-f", "markdown", "-t", "docx", "--toc", "--toc-depth=2",
        "--metadata", "toc-title=Daftar isi", "--metadata", f"date=Untuk Lakuna v{v} · November 2026",
        "--reference-doc", ref, "--lua-filter", lua, "--resource-path", PANDUAN,
        "--highlight-style=monochrome", "-o", keluar_docx, cwd=PANDUAN,
    )
    print(f"DOCX: {keluar_docx}")


def main():
    v = versi()
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        png = render_png(tmp)
        build_pdf(tmp, v, PANDUAN / f"Buku-Panduan-Lakuna-v{v}.pdf")
        build_docx(tmp, png, v, PANDUAN / f"Buku-Panduan-Lakuna-v{v}.docx")


if __name__ == "__main__":
    main()
