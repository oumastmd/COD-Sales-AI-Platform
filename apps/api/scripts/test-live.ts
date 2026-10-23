// Runs the tests that call the real OpenAI (a few cents). By hand only, never in continuous integration.
// The test key comes from apps/api/.env.openai-test (committed on purpose, see CLAUDE.md); a key already in the environment wins.
import { config } from 'dotenv';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('..', import.meta.url));
config({ path: `${root}/.env.openai-test`, quiet: true });
if (!process.env.OPENAI_API_KEY) {
  console.error('test:live needs OPENAI_API_KEY (set it, or restore apps/api/.env.openai-test). Nothing was run.');
  process.exit(1);
}
const result = spawnSync('npx', ['vitest', 'run', '-c', 'vitest.live.config.ts', ...process.argv.slice(2)], { cwd: root, stdio: 'inherit', env: process.env });
process.exit(result.status ?? 1);
