import fs from 'node:fs';
import path from 'node:path';
import { PNG } from 'pngjs';
import pixelmatch from 'pixelmatch';

export const OUT = path.resolve('parity-results');

/** Opens the prototype and returns once its component is ready. Animations are frozen so shots are repeatable. */
export async function openPrototype(page, layout, extra = {}) {
  const url = `http://127.0.0.1:4173/canvas/${layout.board}.dc.html?${new URLSearchParams({ ...layout.params, ...extra })}`;
  await page.goto(url);
  await page.waitForSelector('html[data-dc-ready]');
  await page.addStyleTag({ content: '*{caret-color:transparent!important}' });
  await page.evaluate(() => document.fonts.ready);
}

export async function showPrototype(page, state) {
  await page.evaluate(({ call, ...s }) => {
    const dc = window.__dc;
    dc.upd({ stack: [], sheet: null, demo: null, push: null, toast: null, ...s });
    if (call) { dc[call[0]](...call.slice(1)); dc.upd({ stack: [] }); }
  }, state);
  await page.waitForTimeout(700);
  // Entrance animations end, endless ones (pulses) stop where they are.
  await page.evaluate(() => document.getAnimations().forEach((a) => { try { a.finish(); } catch { a.pause(); } }));
  await page.waitForTimeout(100);
}

/** Opens the Flutter app and turns its accessibility tree on (the page itself is a canvas). */
export async function openFlutter(page, route = '/', query = {}) {
  const q = new URLSearchParams(query).toString();
  await page.goto(`http://127.0.0.1:4280/${q ? `?${q}` : ''}#${route}`);
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 30_000 });
  await page.waitForTimeout(1500);
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  await page.waitForTimeout(500);
}

export async function showFlutter(page, route) {
  await page.evaluate((r) => { location.hash = '#' + r; }, route);
  await page.waitForTimeout(900);
}

/** Presses a control of the Flutter app by its accessible name (theme, language…); scrolls first when it is below the fold. */
export async function pressFlutter(page, label) {
  const find = () => page.evaluate((l) => {
    const text = (e) => ((e.getAttribute('aria-label') || '') + ' ' + [...e.childNodes].filter((n) => n.nodeType === 3).map((n) => n.textContent).join('')).replace(/\s+/g, ' ').trim();
    const el = [...document.querySelectorAll('flt-semantics')].find((e) => e.getAttribute('role') !== null && text(e).startsWith(l));
    if (!el) return false;
    el.click();
    return true;
  }, label);
  for (let i = 0; i < 6; i++) {
    if (await find()) { await page.waitForTimeout(500); return; }
    await page.mouse.move(200, 500);
    await page.mouse.wheel(0, 700);
    await page.waitForTimeout(400);
  }
  throw new Error(`Flutter control not found: ${label}`);
}

const WORD = /[\p{L}\p{N}]+/gu;
export const words = (text) => new Set((text.toLowerCase().normalize('NFC').replaceAll('’', "'").match(WORD) || []).filter((w) => w.length > 0));

/** Text visible in the viewport of the prototype, one string. */
export function prototypeText(page) {
  return page.evaluate(() => {
    const root = document.querySelector('#dc-root .app');
    const vw = innerWidth, vh = innerHeight;
    const out = [];
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    for (let n = walker.nextNode(); n; n = walker.nextNode()) {
      const t = n.textContent.trim();
      if (!t) continue;
      const el = n.parentElement;
      const cs = getComputedStyle(el);
      if (cs.visibility === 'hidden' || cs.display === 'none' || +cs.opacity === 0) continue;
      const r = document.createRange(); r.selectNodeContents(n);
      const b = r.getBoundingClientRect();
      if (b.width === 0 || b.height === 0 || b.bottom <= 0 || b.top >= vh || b.right <= 0 || b.left >= vw) continue;
      // Clipped or covered text (a collapsed sidebar, a hidden sheet) is not visible.
      const hit = document.elementFromPoint(Math.min(Math.max(b.left + 2, 0), vw - 1), Math.min(Math.max(b.top + b.height / 2, 0), vh - 1));
      if (!hit || !(el.contains(hit) || hit.contains(el))) continue;
      out.push(t);
    }
    // aria-labels carry the name of icon-only buttons.
    for (const el of root.querySelectorAll('button[aria-label],input[aria-label],textarea[aria-label],[role=img][aria-label],svg[aria-label],[role=radio][aria-label],[role=switch][aria-label]')) {
      const b = el.getBoundingClientRect();
      if (b.width > 0 && b.height > 0 && b.bottom > 0 && b.top < vh && b.right > 0 && b.left < vw) out.push(el.getAttribute('aria-label'));
    }
    return out.join('\n');
  });
}

/** Text of the Flutter app visible in the viewport (from its accessibility tree: labels and text nodes). */
export function flutterText(page) {
  return page.evaluate(() => {
    const vw = innerWidth, vh = innerHeight;
    const inView = (b) => b.width > 0 && b.height > 0 && b.bottom > 0 && b.top < vh && b.right > 0 && b.left < vw;
    const out = [];
    for (const el of document.querySelectorAll('flt-semantics')) {
      const b = el.getBoundingClientRect();
      if (!inView(b)) continue;
      const label = el.getAttribute('aria-label');
      if (label) out.push(label);
      for (const input of el.querySelectorAll(':scope > input[aria-label], :scope > textarea[aria-label]')) out.push(input.getAttribute('aria-label'));
      for (const n of el.childNodes) if (n.nodeType === 3 && n.textContent.trim()) out.push(n.textContent.trim());
      // Text in a span inside the node (Flutter wraps long labels).
      for (const sp of el.querySelectorAll(':scope > span, :scope > flt-semantics-value')) if (sp.textContent.trim()) out.push(sp.textContent.trim());
    }
    for (const h of document.querySelectorAll('flt-semantics h1, flt-semantics h2, flt-semantics h3, flt-semantics h4')) {
      if (inView(h.getBoundingClientRect()) && h.textContent.trim()) out.push(h.textContent.trim());
    }
    return out.join('\n');
  });
}

export function diffImages(aBuf, bBuf, outPath) {
  const a = PNG.sync.read(aBuf), b = PNG.sync.read(bBuf);
  const { width, height } = a;
  const diff = new PNG({ width, height });
  const count = pixelmatch(a.data, b.data, diff.data, width, height, { threshold: 0.2, includeAA: false });
  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  fs.writeFileSync(outPath, PNG.sync.write(diff));
  // prototype | Flutter | difference, side by side.
  const wide = new PNG({ width: width * 3 + 8, height });
  wide.data.fill(255);
  [a, b, diff].forEach((img, i) => PNG.bitblt(img, wide, 0, 0, width, height, i * (width + 4), 0));
  fs.writeFileSync(outPath.replace('.diff.png', '.cmp.png'), PNG.sync.write(wide));
  return count / (width * height);
}

export function save(name, buf) {
  const p = path.join(OUT, name);
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.writeFileSync(p, buf);
  return p;
}

/** Boxes of the visible text of the prototype: [{ text, x, y, w, h }]. */
export function prototypeBoxes(page) {
  return page.evaluate(() => {
    const root = document.querySelector('#dc-root .app');
    const vw = innerWidth, vh = innerHeight;
    const out = [];
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    for (let n = walker.nextNode(); n; n = walker.nextNode()) {
      const t = n.textContent.replace(/\s+/g, ' ').trim();
      if (!t) continue;
      const el = n.parentElement;
      const cs = getComputedStyle(el);
      if (cs.visibility === 'hidden' || cs.display === 'none' || +cs.opacity === 0) continue;
      const r = document.createRange(); r.selectNodeContents(n);
      const b = r.getBoundingClientRect();
      if (b.width === 0 || b.height === 0 || b.bottom <= 0 || b.top >= vh || b.right <= 0 || b.left >= vw) continue;
      const hit = document.elementFromPoint(Math.min(Math.max(b.left + 2, 0), vw - 1), Math.min(Math.max(b.top + b.height / 2, 0), vh - 1));
      if (!hit || !(el.contains(hit) || hit.contains(el))) continue;
      out.push({ text: t, x: b.x, y: b.y, w: b.width, h: b.height });
    }
    return out;
  });
}

/** Boxes of the text nodes of the Flutter accessibility tree (a node's box is the text's box). */
export function flutterBoxes(page) {
  return page.evaluate(() => {
    const vw = innerWidth, vh = innerHeight;
    const inView = (b) => b.width > 0 && b.height > 0 && b.bottom > 0 && b.top < vh && b.right > 0 && b.left < vw;
    const out = [];
    for (const el of document.querySelectorAll('flt-semantics')) {
      const b = el.getBoundingClientRect();
      if (b.width === 0 || b.height === 0 || b.bottom <= 0 || b.top >= vh || b.right <= 0 || b.left >= vw) continue;
      const own = [...el.childNodes].filter((n) => n.nodeType === 3).map((n) => n.textContent).join('').replace(/\s+/g, ' ').trim();
      const span = el.querySelector(':scope > span');
      const text = own || (span ? span.textContent.replace(/\s+/g, ' ').trim() : '');
      if (text && el.children.length <= 1) out.push({ text, x: b.x, y: b.y, w: b.width, h: b.height });
    }
    for (const h of document.querySelectorAll('flt-semantics h1, flt-semantics h2, flt-semantics h3, flt-semantics h4')) {
      const b = h.getBoundingClientRect();
      if (inView(b) && h.textContent.trim()) out.push({ text: h.textContent.replace(/\s+/g, ' ').trim(), x: b.x, y: b.y, w: b.width, h: b.height });
    }
    return out;
  });
}

const norm = (t) => t.replaceAll('\u00a0', ' ').replaceAll('\u202f', ' ').replaceAll('’', "'").trim();

/** Same text in both: how far the Flutter box is from the prototype's (px). */
export function boxDeltas(protoBoxes, flutterBoxesList, tolerance = 2) {
  const pool = flutterBoxesList.map((b) => ({ ...b, text: norm(b.text), used: false }));
  const deltas = [];
  for (const p of protoBoxes) {
    const t = norm(p.text);
    if (t.length < 2) continue;
    // the nearest unused Flutter box with the same text
    let best = null, bestDist = Infinity;
    for (const f of pool) {
      if (f.used || f.text !== t) continue;
      const d = Math.abs(f.y - p.y) + Math.abs(f.x - p.x);
      if (d < bestDist) { best = f; bestDist = d; }
    }
    if (!best) continue;
    best.used = true;
    const dx = Math.round(best.x - p.x), dy = Math.round(best.y - p.y), dw = Math.round(best.w - p.w), dh = Math.round(best.h - p.h);
    if (Math.abs(dx) > tolerance || Math.abs(dy) > tolerance) deltas.push({ text: t.slice(0, 40), dx, dy, dw, dh });
  }
  return deltas;
}

/** Clicks the first button (or switch) of the prototype whose name contains [text]. */
export async function clickPrototype(page, text) {
  const app = page.locator('#dc-root .app');
  const button = app.getByRole('button', { name: text });
  await ((await button.count()) ? button : app.getByText(text)).first().click();
  await page.waitForTimeout(700);
  await page.evaluate(() => document.getAnimations().forEach((a) => { try { a.finish(); } catch { a.pause(); } }));
  await page.waitForTimeout(100);
}

/** Clicks at a point of both pages (to focus a field). */
export async function clickAt(page, x, y) {
  await page.mouse.click(x, y);
  await page.waitForTimeout(500);
}
