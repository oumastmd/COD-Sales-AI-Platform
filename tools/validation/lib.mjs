// Drives the Flutter web app (live mode) through its accessibility tree, for the real-conditions validation (docs/10-validation).
import { chromium } from '../parity/node_modules/@playwright/test/index.mjs';

export const APP = 'http://127.0.0.1:8765/';

export async function launch({ width = 1280, height = 860, storage } = {}) {
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  const context = await browser.newContext({ viewport: { width, height }, ...(storage ? { storageState: storage } : {}) });
  const page = await context.newPage();
  const errors = [];
  page.on('console', (m) => { if (['error'].includes(m.type())) errors.push(m.text().slice(0, 300)); });
  page.on('response', (r) => { if (r.status() >= 400) errors.push(`HTTP ${r.status()} ${r.request().method()} ${r.url().replace(/\?.*/, m => m.slice(0, 160))}`); });
  page.on('pageerror', (e) => errors.push(String(e).slice(0, 300)));
  return { browser, context, page, errors };
}

export async function open(page, route = '') {
  if (page.url().startsWith(APP)) { await page.evaluate((r) => { location.hash = '#' + r; }, route || '/'); await page.waitForTimeout(1200); return; }
  await page.goto(`${APP}${route ? `#${route}` : ''}`);
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 30_000 });
  await page.waitForTimeout(1500);
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  await page.waitForTimeout(600);
}

/** Everything the accessibility tree shows, one line per node: role | label. */
export const tree = (page) =>
  page.evaluate(() =>
    [...document.querySelectorAll('flt-semantics, input, textarea')]
      .map((e) => {
        if (e.tagName === 'INPUT' || e.tagName === 'TEXTAREA') return `${e.tagName.toLowerCase()} | ${e.getAttribute('aria-label') || ''} = ${e.value}`;
        const own = [...e.childNodes].filter((n) => n.nodeType === 3).map((n) => n.textContent).join('');
        const text = ((e.getAttribute('aria-label') || '') + ' ' + own).replace(/\s+/g, ' ').trim();
        return text ? `${e.getAttribute('role') ?? '-'} | ${text}` : null;
      })
      .filter(Boolean),
  );

export const hash = (page) => page.evaluate(() => location.hash);
export const go = async (page, route, wait = 1200) => { await page.evaluate((r) => { location.hash = '#' + r; }, route); await page.waitForTimeout(wait); };

/** Clicks the first semantics node whose text starts with (or contains, with `contains`) the label. */
export async function press(page, label, { contains = false, wait = 600, nth = 0 } = {}) {
  const at = () => page.evaluate(({ l, contains, nth }) => {
    const text = (e) => ((e.getAttribute('aria-label') || '') + ' ' + [...e.childNodes].filter((n) => n.nodeType === 3).map((n) => n.textContent).join('')).replace(/\s+/g, ' ').trim();
    const els = [...document.querySelectorAll('flt-semantics')].filter((e) => e.getAttribute('role') !== null && (contains ? text(e).includes(l) : text(e).startsWith(l)));
    const el = els[nth];
    if (!el) return null;
    const r = el.getBoundingClientRect();
    return { y: r.y + r.height / 2, vh: innerHeight, vw: innerWidth };
  }, { l: label, contains, nth });
  let box = await at();
  // Below or above the fold: scroll the content (not the sidebar) until the control is in view.
  for (let i = 0; box && (box.y < 50 || box.y > box.vh - 50) && i < 12; i++) {
    await page.mouse.move(box.vw * 0.62, box.vh / 2);
    await page.mouse.wheel(0, box.y > box.vh / 2 ? 400 : -400);
    await page.waitForTimeout(350);
    box = await at();
  }
  if (!box) throw new Error(`control not found: ${label}`);
  const ok = await page.evaluate(({ l, contains, nth }) => {
    const text = (e) => ((e.getAttribute('aria-label') || '') + ' ' + [...e.childNodes].filter((n) => n.nodeType === 3).map((n) => n.textContent).join('')).replace(/\s+/g, ' ').trim();
    const els = [...document.querySelectorAll('flt-semantics')].filter((e) => e.getAttribute('role') !== null && (contains ? text(e).includes(l) : text(e).startsWith(l)));
    els[nth]?.click();
    return Boolean(els[nth]);
  }, { l: label, contains, nth });
  if (!ok) throw new Error(`control not found: ${label}`);
  await page.waitForTimeout(wait);
}

/** Types into the text field with this label (replaces what it holds). */
export async function fill(page, label, value, { nth = 0 } = {}) {
  const find = () => page.evaluate(({ l, nth }) => {
    const el = [...document.querySelectorAll('input, textarea')].filter((e) => (e.getAttribute('aria-label') || '').startsWith(l))[nth];
    if (!el) return null;
    const r = el.getBoundingClientRect();
    return { x: r.x + r.width / 2, y: r.y + r.height / 2, vh: innerHeight, vw: innerWidth };
  }, { l: label, nth });
  let box = await find();
  for (let i = 0; box && (box.y < 70 || box.y > box.vh - 70) && i < 10; i++) {
    await page.mouse.move(box.vw * 0.62, box.vh / 2);
    await page.mouse.wheel(0, box.y > box.vh / 2 ? 400 : -400);
    await page.waitForTimeout(350);
    box = await find();
  }
  if (!box) throw new Error(`field not found: ${label}`);
  await page.mouse.click(box.x, box.y);
  await page.waitForTimeout(250);
  await page.keyboard.press('ControlOrMeta+A');
  if (value === '') await page.keyboard.press('Backspace');
  else await page.keyboard.type(value, { delay: 12 });
  await page.waitForTimeout(250);
}

export const shot = (page, name) => page.screenshot({ path: `/tmp/val-${name}.png` });

/** What the screen says (page text without the desktop sidebar). */
export const text = (page) =>
  page.evaluate(() => {
    const t = document.body.innerText;
    const i = t.indexOf('العربية · RTL');
    return (i >= 0 ? t.slice(i + 14) : t).trim();
  });

import { execFileSync } from 'node:child_process';
/** Runs a query on the local database (container of the local Supabase) and returns the rows as text. */
export const sql = (q) =>
  execFileSync('docker', ['exec', 'supabase_db_cod-sales-ai-platform', 'psql', '-U', 'postgres', '-At', '-F', ' | ', '-c', q], { encoding: 'utf8' }).trim();
