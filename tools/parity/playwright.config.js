import { defineConfig } from '@playwright/test';

// Compares the prototype (served by tools/prototype-viewer on 4173) with the Flutter web build
// (apps/app/build/web on 4280, built with `flutter build web --release --no-web-resources-cdn`), screen by screen.
export default defineConfig({
  testDir: './tests',
  timeout: 90_000,
  workers: 1,
  reporter: [['list']],
  use: { channel: 'chrome', locale: 'fr-FR', deviceScaleFactor: 1 },
  webServer: [
    { command: 'node ../prototype-viewer/server.mjs', url: 'http://127.0.0.1:4173/', reuseExistingServer: true },
    {
      command: 'python3 -I -m http.server 4280 --bind 127.0.0.1 --directory ../../apps/app/build/web',
      url: 'http://127.0.0.1:4280/',
      reuseExistingServer: true,
    },
  ],
});
