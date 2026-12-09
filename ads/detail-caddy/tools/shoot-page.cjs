// Screenshots a full HTML page (used for the storyboard sheets).
// Usage: node shoot-page.cjs <page.html> <out.png> [viewportWidth=1200] [scale=2]
const { chromium } = require('playwright');
const path = require('path');

const [, , htmlArg, pngArg, widthArg = '1200', scaleArg = '2'] = process.argv;
if (!htmlArg || !pngArg) {
  console.error('usage: node shoot-page.cjs <page.html> <out.png> [width] [scale]');
  process.exit(2);
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({
    viewport: { width: Number(widthArg), height: 900 },
    deviceScaleFactor: Number(scaleArg),
  });
  await page.goto('file://' + path.resolve(htmlArg));
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: path.resolve(pngArg), fullPage: true });
  await browser.close();
  console.log('wrote', path.resolve(pngArg));
})().catch(err => {
  console.error(err);
  process.exit(1);
});
