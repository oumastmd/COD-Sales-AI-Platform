// Local Supabase database (npx supabase start); the same values `npx supabase status` prints. Not a secret: local only.
export const TEST_DATABASE_URL = process.env.TEST_DATABASE_URL ?? 'postgresql://postgres:postgres@127.0.0.1:54322/postgres';

export const TEST_APP_SECRET = 'test-app-secret';
export const TEST_VERIFY_TOKEN = 'test-verify-token';

export function useTestEnv(options: { queue?: boolean } = {}): void {
  process.env.NODE_ENV = 'test';
  process.env.LOG_LEVEL = 'silent';
  process.env.DATABASE_URL = TEST_DATABASE_URL;
  process.env.QUEUE_ENABLED = options.queue ? 'true' : 'false';
  process.env.CONVERSATION_TURN_DELAY_SECONDS = '1';
  process.env.WHATSAPP_RATES_USD = '{"marketing":0.05,"utility":0.01}';
  process.env.USD_TO_DH = '10';
  // Fake secrets: they only exist for tests.
  process.env.WHATSAPP_APP_SECRET = TEST_APP_SECRET;
  process.env.WHATSAPP_VERIFY_TOKEN = TEST_VERIFY_TOKEN;
}
