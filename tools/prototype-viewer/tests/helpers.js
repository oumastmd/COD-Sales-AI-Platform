import { expect } from '@playwright/test';

export const MOBILE = { width: 390, height: 844 };
export const DESKTOP = { width: 1280, height: 800 };

export function trackErrors(page) {
  const errors = [];
  page.on('pageerror', (e) => errors.push(String(e)));
  page.on('console', (m) => {
    if (m.type() === 'error' && !m.text().startsWith('Failed to load resource')) errors.push(m.text());
  });
  page.on('response', (r) => {
    if (r.status() >= 400 && !r.url().endsWith('/favicon.ico')) errors.push(`${r.status()} ${r.url()}`);
  });
  return errors;
}

export async function open(page, board, params = {}) {
  await page.goto(`/canvas/${board}.dc.html?${new URLSearchParams(params)}`);
  await page.waitForSelector('html[data-dc-ready]');
  await expect(page.locator('#dc-root .app').first()).toBeVisible();
}

export async function shot(page, name) {
  await page.screenshot({ path: `test-results/shots/${name}.png` });
}
