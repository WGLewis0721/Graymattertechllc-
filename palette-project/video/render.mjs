// node render.mjs --w 1920 --from 0 --to 2160 --workers 4 --out frames
// node render.mjs --w 640 --times 2,7,12,17,24,30,35,41,46,50,57,62,67,73,78,84,88 --out preview
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import {chromium} from 'playwright';

const arg = (k, d) => { const i = process.argv.indexOf('--' + k); return i > -1 ? process.argv[i + 1] : d; };
const W = +arg('w', 1920), OUT = arg('out', 'frames'), WORKERS = +arg('workers', 4), PAGE = arg('page', 'film.html'), NS = arg('n', '');
const FPS = 24;
let frames;
if (arg('times')) frames = arg('times').split(',').map(x => Math.round(+x * FPS));
else { const a = +arg('from', 0), b = +arg('to', 2160); frames = Array.from({length: b - a}, (_, i) => a + i); }
fs.mkdirSync(OUT, {recursive: true});

const root = path.resolve('.');
const mime = {'.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.woff2': 'font/woff2', '.json': 'application/json'};
const server = http.createServer((req, res) => {
  const p = path.join(root, decodeURIComponent(req.url.split('?')[0]).replace(/^\/$/, '/film.html'));
  if (!p.startsWith(root) || !fs.existsSync(p) || fs.statSync(p).isDirectory()) { res.writeHead(404); return res.end(); }
  res.writeHead(200, {'content-type': mime[path.extname(p)] || 'application/octet-stream'}); fs.createReadStream(p).pipe(res);
}).listen(0);
const port = server.address().port;

const browser = await chromium.launch({executablePath: process.env.CHROME || '/opt/pw-browsers/chromium', args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-dev-shm-usage']});
const todo = frames.filter(f => !fs.existsSync(path.join(OUT, String(f).padStart(5, '0') + '.jpg')));
let done = 0; const t0 = Date.now();
async function worker(id) {
  const page = await browser.newPage({viewport: {width: W, height: Math.round(W * 9 / 16)}});
  page.on('pageerror', e => console.error('PAGE ERROR', e.message));
  page.on('console', m => { if (m.type() === 'error') console.error('console:', m.text()); });
  await page.goto(`http://localhost:${port}/${PAGE}?w=${W}${NS ? '&n=' + NS : ''}`);
  await page.waitForFunction('window.__ready === true', null, {timeout: 300000});
  for (;;) {
    const f = todo.shift(); if (f === undefined) break;
    const url = await page.evaluate(f => window.setFrame(f), f);
    fs.writeFileSync(path.join(OUT, String(f).padStart(5, '0') + '.jpg'), Buffer.from(url.split(',')[1], 'base64'));
    done++;
    if (done % 10 === 0 || done === frames.length) { const el = (Date.now() - t0) / 1000; console.log(`${done}/${frames.length}  ${(el / done).toFixed(2)} s/frame  eta ${Math.round((frames.length - done) * el / done / 60)} min`); }
  }
  await page.close();
}
await Promise.all(Array.from({length: Math.min(WORKERS, todo.length || 1)}, (_, i) => worker(i)));
await browser.close(); server.close();
console.log('done', frames.length, 'frames in', ((Date.now() - t0) / 1000).toFixed(0), 's');
