// Makes the PNGs of the proposed trees from the SVGs tools/design/techtree_1222.py writes:
//   node tools/design/techtree_1222_png.js docs/cloud-run-1222-techtree-shots
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
(async () => {
  const dir = path.resolve(process.argv[2]);
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1600, height: 860 }, deviceScaleFactor: 2 });
  for (const f of fs.readdirSync(dir).filter((n) => n.endsWith('.svg'))) {
    await page.setContent(`<body style="margin:0">${fs.readFileSync(path.join(dir, f), 'utf8')}</body>`);
    await page.screenshot({ path: path.join(dir, f.replace('.svg', '.png')) });
  }
  await browser.close();
})();
