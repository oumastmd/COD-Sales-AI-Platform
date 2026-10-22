import { test, expect } from '@playwright/test';
import fs from 'node:fs';
import path from 'node:path';
import { SCREENS, LAYOUTS } from '../screens.mjs';
import {
  OUT, openPrototype, showPrototype, openFlutter, showFlutter, pressFlutter, prototypeText, flutterText, words, diffImages, save, prototypeBoxes, flutterBoxes, boxDeltas,
} from '../lib.mjs';

// Share of pixels allowed to differ (text anti-aliasing between the DOM and the canvas, pulsing dots…) and words allowed to differ.
// In Arabic, lines that mix Arabic and Latin text break at other places than in the browser, which moves the text below them.
const MAX_PIXELS = { light: 0.03, dark: 0.03, arabic: 0.06, night: 0.03, loading: 0.03, empty: 0.03, error: 0.03 };
const MAX_WORDS = Number(process.env.MAX_WORDS ?? 0);

// The prototype is driven by its component state, Flutter by the same properties in the address (`?theme=sombre&…`).
const VARIANTS = {
  light: { proto: {}, flutter: {} },
  dark: { proto: { theme: 'dark' }, flutter: { theme: 'sombre' } },
  arabic: { proto: { lang: 'ar' }, flutter: { langue: 'arabe' } },
  night: { proto: { night: true }, flutter: { heure: 'nuit' } },
  loading: { proto: { etat: 'chargement' }, flutter: { etat: 'chargement' }, lists: true },
  empty: { proto: { etat: 'vide' }, flutter: { etat: 'vide' }, lists: true },
  error: { proto: { etat: 'erreur' }, flutter: { etat: 'erreur' }, lists: true },
};
const only = (process.env.ONLY || '').split(',').filter(Boolean);
const variantNames = (process.env.VARIANTS || 'light').split(',');

fs.mkdirSync(OUT, { recursive: true });

for (const [layoutName, layout] of Object.entries(LAYOUTS)) {
  for (const variantName of variantNames) {
    const variant = VARIANTS[variantName];
    test(`${layoutName} · ${variantName}`, async ({ browser }) => {
      const results = [];
      const ctx = { viewport: layout.viewport, locale: 'fr-FR', deviceScaleFactor: 1 };
      const protoPage = await (await browser.newContext(ctx)).newPage();
      const flutterPage = await (await browser.newContext(ctx)).newPage();
      await openPrototype(protoPage, layout);
      await openFlutter(flutterPage, '/', variant.flutter);
      if (Object.keys(variant.proto).length) await protoPage.evaluate((s) => window.__dc.upd(s), variant.proto);

      for (const screen of SCREENS) {
        if (screen.only && screen.only !== layoutName) continue;
        if (variant.lists && !screen.lists) continue;
        if (only.length && !only.includes(screen.id)) continue;
        const key = `${layoutName}-${variantName}-${screen.id}`;
        await showPrototype(protoPage, screen.proto);
        await showFlutter(flutterPage, screen.route);
        const a = await protoPage.screenshot();
        const b = await flutterPage.screenshot();
        save(`${key}.proto.png`, a);
        save(`${key}.flutter.png`, b);
        const pixels = diffImages(a, b, path.join(OUT, `${key}.diff.png`));
        const pw = words(await prototypeText(protoPage)), fw = words(await flutterText(flutterPage));
        const missing = [...pw].filter((w) => !fw.has(w)); // in the prototype, not in Flutter
        const extra = [...fw].filter((w) => !pw.has(w)); // in Flutter, not in the prototype
        const moved = boxDeltas(await prototypeBoxes(protoPage), await flutterBoxes(flutterPage));
        results.push({ key, pixels: Number(pixels.toFixed(4)), missing, extra, moved });
        expect.soft(pixels, `${key}: pixels that differ`).toBeLessThanOrEqual(Number(process.env.MAX_PIXELS ?? MAX_PIXELS[variantName]));
        // The accessibility tree of Flutter does not carry every text that is drawn (the subtitle of a switch row, a list row
        // read as one label, the decorative pictures of « Bienvenue »): the words are reported, the pixels decide. Set
        // MAX_WORDS to also assert them.
        if (process.env.MAX_WORDS !== undefined) expect.soft(missing.filter((w) => w.length >= 4 && !/^\d+$/.test(w)).length, `${key}: words of the prototype missing in Flutter (${missing})`).toBeLessThanOrEqual(MAX_WORDS);
      }
      fs.writeFileSync(path.join(OUT, `results-${layoutName}-${variantName}.json`), JSON.stringify(results, null, 1));
    });
  }
}
