// Captures of every screen of the app in Arabic (mobile and desktop) for the owner's review:
//   cd tools/parity && node captures-ar.mjs      (needs apps/app/build/web: flutter build web --release --no-web-resources-cdn)
// Not a test: it only writes docs/11-generic-platform/captures-ar/<screen>-<mobile|desktop>.png.
import fs from 'node:fs';
import path from 'node:path';
import { chromium } from '@playwright/test';
import { openFlutter } from './lib.mjs';
import { spawn } from 'node:child_process';

const out = path.resolve('../../docs/11-generic-platform/captures-ar');
fs.mkdirSync(out, { recursive: true });
const screens = {
  accueil: '/', conversations: '/conversations', conversation: '/conversations/c1', questions: '/questions', 'a-traiter': '/a-traiter',
  commandes: '/commandes', commande: '/commandes/1045', validation: '/validation', produits: '/produits', categories: '/categories',
  packs: '/packs', villes: '/villes', livreurs: '/livreurs', 'configuration-ia': '/configuration-ia', reglages: '/reglages',
  regles: '/regles', appris: '/appris', 'bac-a-sable': '/bac-a-sable', couts: '/couts', statistiques: '/statistiques',
  notifications: '/notifications', plus: '/plus', bienvenue: '/bienvenue', connexion: '/connexion', verrouillage: '/verrouillage',
};
const sizes = { desktop: { width: 1280, height: 800 }, mobile: { width: 390, height: 844 } };

const server = spawn('python3', ['-I', '-m', 'http.server', '4280', '--bind', '127.0.0.1', '--directory', '../../apps/app/build/web'], { stdio: 'ignore' });
await new Promise((r) => setTimeout(r, 1500));
const browser = await chromium.launch({ channel: 'chrome' });
try {
  for (const [size, viewport] of Object.entries(sizes)) {
    const context = await browser.newContext({ viewport, deviceScaleFactor: 1, locale: 'ar' });
    for (const [name, route] of Object.entries(screens)) {
      const page = await context.newPage();
      await openFlutter(page, route, { langue: 'arabe' });
      await page.waitForTimeout(800);
      await page.screenshot({ path: path.join(out, `${name}-${size}.png`) });
      console.log(`${name}-${size}`);
      await page.close();
    }
    await context.close();
  }
} finally {
  await browser.close();
  server.kill();
}
