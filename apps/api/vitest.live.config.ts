import swc from 'unplugin-swc';
import { defineConfig } from 'vitest/config';

// Tests that call the real OpenAI: run by hand with `npm run test:live`.
export default defineConfig({
  plugins: [swc.vite({ module: { type: 'es6' } })],
  test: { fileParallelism: false, include: ['test/live/**/*.live.ts'], setupFiles: ['reflect-metadata'], testTimeout: 120_000 },
});
