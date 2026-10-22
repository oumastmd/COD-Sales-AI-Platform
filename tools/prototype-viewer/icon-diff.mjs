// Compares every glyph of the prototype's icon table (`IC` in prototype/canvas/Main.dc.html) with the SVG the Flutter app
// uses for it, by drawing both at 96 px and counting the pixels that differ. 0.000 means identical.
//   node tools/prototype-viewer/icon-diff.mjs
// The `map` below says which asset stands for which glyph.
import { chromium } from 'playwright';
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../../', import.meta.url));
const html = fs.readFileSync(`${root}prototype/canvas/Main.dc.html`, 'utf8');
const start = html.indexOf('const IC = {');
const table = html.slice(start, html.indexOf('};', start));
const IC = Object.fromEntries([...table.matchAll(/\b(\w+):'([^']*)'/g)].map((m) => [m[1], m[2]]));

const map = {
  home: 'extra/home', chat: 'extra/chat', bag: 'extra/bag', ring: 'extra/ring', grid: 'extra/grid', play: 'extra/play', pause: 'extra/pause',
  box: 'extra/box', pin: 'extra/pin', coin: 'extra/coin', ai: 'extra/ai', alert: 'extra/alert', bell: 'extra/bell', check: 'extra/check',
  dcheck: 'extra/dcheck', x: 'close', back: 'extra/back', chev: 'extra/chev', search: 'extra/search', send: 'extra/send', hand: 'extra/hand',
  moon: 'extra/moon', sun: 'extra/sun', book: 'extra/book', shield: 'extra/shield', flask: 'extra/flask', truck: 'extra/truck',
  chart: 'extra/chart', sliders: 'extra/sliders', tag: 'extra/tag', download: 'extra/download', clock: 'extra/clock', image: 'extra/image',
  video: 'extra/video', plus: 'plus', minus: 'extra/minus', edit: 'extra/edit', trash: 'extra/trash', undo: 'extra/undo', lock: 'extra/lock',
  globe: 'extra/globe', ad: 'extra/ad', inbox: 'extra/inbox', reset: 'extra/reset', playc: 'extra/play-circle', star: 'extra/star',
  cal: 'extra/cal', logout: 'extra/logout', phoneOff: 'extra/phone-off', copy: 'extra/copy', doc: 'extra/doc', trend: 'extra/trend',
  wa: 'extra/wa', user: 'extra/user', skip: 'extra/skip', gift: 'extra/gift',
};

const browser = await chromium.launch({ channel: 'chrome' });
const page = await browser.newPage();
const rows = [];
for (const [key, file] of Object.entries(map)) {
  const path = `${root}apps/app/assets/icons/${file}.svg`;
  if (!fs.existsSync(path) || !IC[key]) { rows.push([key, file, 'MISSING']); continue; }
  const ours = fs.readFileSync(path, 'utf8').replace(/stroke="#[0-9a-fA-F]{3,6}"/, 'stroke="#000"').replace('width="24" height="24"', 'width="96" height="96"');
  const theirs = `<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="${IC[key]}"/></svg>`;
  const diff = await page.evaluate(async ([a, b]) => {
    const load = (svg) => new Promise((resolve, reject) => { const img = new Image(); img.onload = () => resolve(img); img.onerror = reject; img.src = 'data:image/svg+xml;utf8,' + encodeURIComponent(svg); });
    const pixels = async (svg) => { const img = await load(svg); const canvas = document.createElement('canvas'); canvas.width = canvas.height = 96; const g = canvas.getContext('2d'); g.drawImage(img, 0, 0, 96, 96); return g.getImageData(0, 0, 96, 96).data; };
    const [p, q] = [await pixels(a), await pixels(b)];
    let drawn = 0, differing = 0;
    for (let i = 3; i < p.length; i += 4) { const x = p[i] > 100, y = q[i] > 100; if (x || y) drawn++; if (x !== y) differing++; }
    return differing / Math.max(drawn, 1);
  }, [ours, theirs]);
  rows.push([key, file, diff.toFixed(3)]);
}
await browser.close();
rows.sort((a, b) => parseFloat(b[2]) - parseFloat(a[2]));
for (const row of rows) console.log(row.join('  '));
const worst = Math.max(...rows.map((r) => (r[2] === 'MISSING' ? 1 : parseFloat(r[2]))));
if (worst > 0) { console.error(`\n${rows.filter((r) => r[2] !== '0.000').length} glyph(s) differ`); process.exit(1); }
