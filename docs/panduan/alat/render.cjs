// Alat bantu build buku panduan (dipanggil dari build.py).
//   node render.cjs png <masuk.svg> <keluar.png> <lebar-px>
//   node render.cjs pdf <masuk.html> <keluar.pdf> [teks-kaki]
// Memakai Playwright + Chromium yang sudah terpasang.
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');

(async () => {
  const [mode, input, output, extra] = process.argv.slice(2);
  const browser = await chromium.launch();
  try {
    if (mode === 'png') {
      const width = Number(extra || 2000);
      const page = await browser.newPage({ deviceScaleFactor: 1 });
      const fonts = process.env.FONT_DIR ? `
        @font-face { font-family: "DM Sans"; src: url("${process.env.FONT_DIR}/pdf/DMSans-Regular.ttf"); font-weight: 400; }
        @font-face { font-family: "DM Sans"; src: url("${process.env.FONT_DIR}/pdf/DMSans-SemiBold.ttf"); font-weight: 600 700; }
        @font-face { font-family: "Montserrat"; src: url("${process.env.FONT_DIR}/Montserrat/Montserrat.ttf"); font-weight: 100 900; }` : '';
      const svgText = fs.readFileSync(input, 'utf8');
            fs.writeFileSync(output + '.html', `<!doctype html><html><head><style>${fonts} body{margin:0}</style></head><body>${svgText}</body></html>`);
      await page.goto('file://' + path.resolve(output + '.html'));
      const box = await page.evaluate((w) => {
        const svg = document.querySelector('svg');
        const vb = svg.viewBox.baseVal;
        const h = Math.round(w * vb.height / vb.width);
        svg.setAttribute('width', w);
        svg.setAttribute('height', h);
        svg.style.display = 'block';
        return { w, h };
      }, width);
      await page.setViewportSize({ width: box.w, height: box.h });
      await page.evaluate(() => document.fonts.ready);
      await page.screenshot({ path: output, clip: { x: 0, y: 0, width: box.w, height: box.h } });
      fs.unlinkSync(output + '.html');
    } else if (mode === 'pdf') {
      const page = await browser.newPage();
      await page.goto('file://' + path.resolve(input), { waitUntil: 'load' });
      await page.evaluate(() => document.fonts.ready);
      const withFooter = Boolean(extra);
      await page.pdf({
        path: output,
        format: 'A4',
        printBackground: true,
        displayHeaderFooter: withFooter,
        headerTemplate: '<div></div>',
        footerTemplate: withFooter
          ? `<div style="width:100%;font-size:8px;color:#71717A;padding:0 18mm;display:flex;justify-content:space-between;font-family:Arial,sans-serif"><span>${extra}</span><span class="pageNumber"></span></div>`
          : '<div></div>',
        // Tanpa teks kaki (sampul + daftar isi) margin diambil dari @page di HTML.
        ...(withFooter ? { margin: { top: '18mm', bottom: '20mm', left: '18mm', right: '18mm' } } : { preferCSSPageSize: true }),
      });
    } else {
      throw new Error('mode tidak dikenal: ' + mode);
    }
  } finally {
    await browser.close();
  }
})().catch((e) => { console.error(e); process.exit(1); });
