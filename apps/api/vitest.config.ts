import swc from 'unplugin-swc';
import { defineConfig } from 'vitest/config';

export default defineConfig({
  // Vitest transpiles with esbuild, which does not emit decorator metadata: SWC does (NestJS needs it).
  plugins: [swc.vite({ module: { type: 'es6' } })],
  test: { fileParallelism: false, include: ['src/**/*.test.ts', 'test/**/*.test.ts'], setupFiles: ['reflect-metadata'] },
});
