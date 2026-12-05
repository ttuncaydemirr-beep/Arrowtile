// Arrowtile — SVG → PNG çizici (Chromium/Playwright, saydam zemin). tools/android/make-icons.py kullanır.
// Kullanım: node tools/android/render-svg.js isler.json   — isler.json: [{"svg": "<svg ...>", "px": 432, "out": "yol.png"}, ...]
'use strict';
const { chromium } = require('playwright');
const fs = require('fs');

(async () => {
  const jobs = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  const browser = await chromium.launch();
  const page = await browser.newPage();
  for (const j of jobs) {
    await page.setViewportSize({ width: j.px, height: j.px });
    await page.setContent('<!doctype html><html><head><style>html,body{margin:0;background:transparent}' +
      `svg{display:block;width:${j.px}px;height:${j.px}px}</style></head><body>${j.svg}</body></html>`);
    await page.screenshot({ path: j.out, omitBackground: true, clip: { x: 0, y: 0, width: j.px, height: j.px } });
  }
  await browser.close();
})().catch((e) => { console.error(e); process.exit(1); });
