import { execFileSync } from 'node:child_process';
import { homedir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

let cached: { url: string; secretKey: string; publishableKey: string } | undefined;

/** The URL and secret key of the LOCAL Supabase (read from the CLI; local only, never written anywhere). */
export function localSupabase(): { url: string; secretKey: string; publishableKey: string } {
  if (cached) return cached;
  if (process.env.TEST_SUPABASE_URL && process.env.TEST_SUPABASE_SECRET_KEY && process.env.TEST_SUPABASE_PUBLISHABLE_KEY) {
    return (cached = { url: process.env.TEST_SUPABASE_URL, secretKey: process.env.TEST_SUPABASE_SECRET_KEY, publishableKey: process.env.TEST_SUPABASE_PUBLISHABLE_KEY });
  }
  const root = join(dirname(fileURLToPath(import.meta.url)), '../../../..');
  const output = execFileSync('npx', ['supabase', 'status', '-o', 'env'], {
    cwd: root,
    encoding: 'utf8',
    env: { ...process.env, PATH: `${homedir()}/.local/bin:${process.env.PATH}`, DOCKER_HOST: process.env.DOCKER_HOST ?? `unix://${homedir()}/.colima/default/docker.sock` },
  });
  const value = (name: string) => new RegExp(`^${name}="?([^"\\n]+)"?$`, 'm').exec(output)?.[1];
  const url = value('API_URL');
  const secretKey = value('SECRET_KEY');
  const publishableKey = value('PUBLISHABLE_KEY');
  if (!url || !secretKey || !publishableKey) throw new Error('local Supabase is not running (npx supabase start)');
  return (cached = { url, secretKey, publishableKey });
}
