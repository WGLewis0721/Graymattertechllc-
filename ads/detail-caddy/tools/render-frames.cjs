// Renders a time-driven HTML animatic to numbered JPEG frames.
// Usage: node render-frames.cjs <index.html> <outDir> [fps=30] [seconds=15]
// The page must define window.render(t), where t is the time in seconds.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const [, , htmlArg, outArg, fpsArg = '30', secArg = '15'] = process.argv;
if (!htmlArg || !outArg) {
  console.error('usage: node render-frames.cjs <index.html> <outDir> [fps] [seconds]');
  process.exit(2);
}
const fps = Number(fpsArg);
const seconds = Number(secArg);
const outDir = path.resolve(outArg);
fs.rmSync(outDir, { recursive: true, force: true });
fs.mkdirSync(outDir, { recursive: true });

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1080, height: 1920 }, deviceScaleFactor: 1 });
  await page.goto('file://' + path.resolve(htmlArg));
  await page.evaluate(() => document.fonts.ready);
  const total = Math.round(fps * seconds);
  for (let i = 0; i < total; i++) {
    await page.evaluate(t => window.render(t), i / fps);
    await page.screenshot({
      path: path.join(outDir, `f${String(i).padStart(4, '0')}.jpg`),
      type: 'jpeg',
      quality: 95,
    });
  }
  await browser.close();
  console.log(`rendered ${total} frames to ${outDir}`);
})().catch(err => {
  console.error(err);
  process.exit(1);
});
