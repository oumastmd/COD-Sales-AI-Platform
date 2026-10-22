import { test, expect } from '@playwright/test';
import { writeFile, mkdir } from 'node:fs/promises';
import { DESKTOP, trackErrors, open, shot } from './helpers.js';

test.use({ viewport: DESKTOP });

test('every sidebar screen renders without errors', async ({ page }) => {
  const errors = trackErrors(page);
  await open(page, 'Desktop');
  const labels = await page.locator('.side button.nav[aria-label]').evaluateAll((els) => els.map((e) => e.getAttribute('aria-label')));
  expect(labels.length).toBeGreaterThan(10);
  const inventory = {};
  for (const [i, label] of labels.entries()) {
    await page.locator(`.side button.nav[aria-label="${label}"]`).click();
    await expect(page.locator('.side button.nav.on')).toHaveAttribute('aria-label', label);
    await page.waitForTimeout(300);
    await shot(page, `desktop-${String(i + 1).padStart(2, '0')}-${label.replace(/[^\p{L}\p{N}]+/gu, '-').toLowerCase()}`);
    inventory[label] = await page.locator('.main button:visible').evaluateAll((els) => els.map((e) => (e.innerText || e.getAttribute('aria-label') || '').trim().replace(/\s+/g, ' ')).filter(Boolean));
  }
  await mkdir('test-results', { recursive: true });
  await writeFile('test-results/desktop-buttons.json', JSON.stringify(inventory, null, 1));
  expect(errors).toEqual([]);
});
