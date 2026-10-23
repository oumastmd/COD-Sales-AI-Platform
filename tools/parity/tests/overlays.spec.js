import { test, expect } from '@playwright/test';
import path from 'node:path';
import { SCREENS, LAYOUTS } from '../screens.mjs';
import {
  OUT, openPrototype, showPrototype, openFlutter, showFlutter, pressFlutter, clickPrototype, clickAt, diffImages, save,
} from '../lib.mjs';

// Sheets, forms and one-gesture actions: the screen is opened, a control is pressed in both apps, and the result is compared.
const MAX_PIXELS = Number(process.env.MAX_PIXELS ?? 0.04);
const screenOf = (id) => SCREENS.find((s) => s.id === id);

const SCENARIOS = [
  { id: 'pause-sheet', screen: 'home', click: 'Pause' },
  { id: 'new-order-sheet', screen: 'orders', click: 'Nouvelle' },
  { id: 'status-sheet', screen: 'order', click: 'Changer le statut' },
  { id: 'city-sheet', screen: 'cities', click: 'Ajouter' },
  { id: 'courier-sheet', screen: 'couriers', click: 'Ajouter' },
  { id: 'offer-sheet', screen: 'packs', click: 'Créer une offre' },
  { id: 'pack-sheet', screen: 'packs', click: 'Créer une parure' },
  { id: 'learned-edit', screen: 'learned', click: 'Modifier' },
  { id: 'take-over', screen: 'convs', click: 'Prendre la main', desktopOnly: true },
  { id: 'validate-one', screen: 'validate', click: 'Valider la commande' },
  { id: 'later', screen: 'validate', click: 'Plus tard' },
  { id: 'orders-validate', screen: 'orders', click: 'Valider', flutterClick: '3 commandes à valider', mobileOnly: true },
  { id: 'login-focus', screen: 'login', focus: { mobile: [195, 372], desktop: [640, 372] } },
  { id: 'sandbox-reset', screen: 'sandbox', click: 'Réinitialiser' },
  { id: 'rules-add', screen: 'rules', click: 'Ajouter' },
  { id: 'notifs-lock', screen: 'notifs', click: 'Écran verrouillé' },
];

for (const [layoutName, layout] of Object.entries(LAYOUTS)) {
  for (const sc of SCENARIOS) {
    if (sc.desktopOnly && layoutName !== 'desktop') continue;
    if (sc.mobileOnly && layoutName !== 'mobile') continue;
    test(`${layoutName} · ${sc.id}`, async ({ browser }) => {
      const ctx = { viewport: layout.viewport, locale: 'fr-FR', deviceScaleFactor: 1 };
      const screen = screenOf(sc.screen);
      const key = `${layoutName}-act-${sc.id}`;
      const protoPage = await (await browser.newContext(ctx)).newPage();
      const flutterPage = await (await browser.newContext(ctx)).newPage();
      await openPrototype(protoPage, layout);
      await openFlutter(flutterPage, screen.route);
      await showPrototype(protoPage, screen.proto);
      await showFlutter(flutterPage, screen.route);
      if (sc.click) {
        await clickPrototype(protoPage, sc.click);
        await pressFlutter(flutterPage, sc.flutterClick ?? sc.click);
        await flutterPage.waitForTimeout(700);
      } else if (sc.focus) {
        const [x, y] = sc.focus[layoutName];
        await clickAt(protoPage, x, y);
        await clickAt(flutterPage, x, y);
      }
      const a = await protoPage.screenshot();
      const b = await flutterPage.screenshot();
      save(`${key}.proto.png`, a);
      save(`${key}.flutter.png`, b);
      const pixels = diffImages(a, b, path.join(OUT, `${key}.diff.png`));
      console.log(`${(pixels * 100).toFixed(1).padStart(5)} %  ${key}`);
      expect(pixels, `${key}: pixels that differ`).toBeLessThanOrEqual(MAX_PIXELS);
    });
  }
}
