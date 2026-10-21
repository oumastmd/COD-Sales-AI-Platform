import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: './tests',
  timeout: 60_000,
  reporter: [['list']],
  use: {
    baseURL: 'http://127.0.0.1:4173',
    channel: 'chrome',
    locale: 'fr-FR',
  },
  webServer: {
    command: 'node server.mjs',
    url: 'http://127.0.0.1:4173/',
    reuseExistingServer: true,
  },
});
