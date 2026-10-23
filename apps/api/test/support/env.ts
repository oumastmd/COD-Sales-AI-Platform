// Local Supabase database (npx supabase start); the same values `npx supabase status` prints. Not a secret: local only.
export const TEST_DATABASE_URL = process.env.TEST_DATABASE_URL ?? 'postgresql://postgres:postgres@127.0.0.1:54322/postgres';

export function useTestEnv(): void {
  process.env.NODE_ENV = 'test';
  process.env.LOG_LEVEL = 'silent';
  process.env.DATABASE_URL = TEST_DATABASE_URL;
}
