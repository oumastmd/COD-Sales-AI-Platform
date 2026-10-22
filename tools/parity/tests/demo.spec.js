import { test, expect } from '@playwright/test';
import path from 'node:path';
import { LAYOUTS } from '../screens.mjs';
import { OUT, openPrototype, openFlutter, showFlutter, pressFlutter, diffImages, save } from '../lib.mjs';

// The guided demo, step by step: both apps are started, then pushed one step at a time with « Étape suivante », and each step is compared.
const MAX_PIXELS = Number(process.env.MAX_PIXELS ?? 0.06);
const STEPS = 32;

for (const [layoutName, layout] of Object.entries(LAYOUTS)) {
  test(`${layoutName} · guided demo`, async ({ browser }) => {
    test.setTimeout(900_000);
    const ctx = { viewport: layout.viewport, locale: 'fr-FR', deviceScaleFactor: 1 };
    const protoPage = await (await browser.newContext(ctx)).newPage();
    const flutterPage = await (await browser.newContext(ctx)).newPage();
    await openPrototype(protoPage, layout);
    await openFlutter(flutterPage, '/');
    if (layoutName === 'mobile') await showFlutter(flutterPage, '/plus');
    await pressFlutter(flutterPage, 'Démo guidée');
    await protoPage.evaluate(() => window.__dc.startDemo());
    const rows = [];
    for (let i = 0; i < STEPS; i++) {
      await protoPage.evaluate(() => window.__dc.demoNext());
      await pressFlutter(flutterPage, 'Étape suivante').catch(() => {});
      // Paused after each step so nothing moves on its own; toasts (3.8 s) are gone and typing is done when the shot is taken.
      await protoPage.evaluate(() => { if (window.__dc.st.demo && !window.__dc.st.demo.end) window.__dc.demoPause(); });
      await pressFlutter(flutterPage, 'Mettre la démo en pause').catch(() => {});
      await flutterPage.waitForTimeout(4300);
      await protoPage.evaluate(() => document.getAnimations().forEach((a) => { try { a.finish(); } catch { a.pause(); } }));
      const a = await protoPage.screenshot();
      const b = await flutterPage.screenshot();
      const key = `${layoutName}-demo-${String(i + 1).padStart(2, '0')}`;
      save(`${key}.proto.png`, a);
      save(`${key}.flutter.png`, b);
      const pixels = diffImages(a, b, path.join(OUT, `${key}.diff.png`));
      rows.push([key, pixels]);
      console.log(`${(pixels * 100).toFixed(1).padStart(5)} %  ${key}`);
      expect.soft(pixels, `${key}: pixels that differ`).toBeLessThanOrEqual(MAX_PIXELS);
    }
  });
}
