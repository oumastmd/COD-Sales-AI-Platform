import { test, expect } from '@playwright/test';
import { MOBILE, DESKTOP, trackErrors, open, shot } from './helpers.js';

test.describe('mobile', () => {
  test.use({ viewport: MOBILE });

  test('intro then home render without errors', async ({ page }) => {
    const errors = trackErrors(page);
    await open(page, 'Main');
    await shot(page, 'mobile-intro');
    await open(page, 'Main', { depart: 'accueil' });
    await shot(page, 'mobile-home');
    expect(errors).toEqual([]);
  });
});

test.describe('desktop', () => {
  test.use({ viewport: DESKTOP });

  test('home renders without errors', async ({ page }) => {
    const errors = trackErrors(page);
    await open(page, 'Desktop');
    await shot(page, 'desktop-home');
    expect(errors).toEqual([]);
  });
});
