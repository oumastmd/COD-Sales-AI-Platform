import { z } from 'zod';

const aiPriceSchema = z.object({
  input: z.number().nonnegative().optional(),
  cachedInput: z.number().nonnegative().optional(),
  output: z.number().nonnegative().optional(),
  perMinute: z.number().nonnegative().optional(),
});
const aiPricesSchema = z.record(z.string(), aiPriceSchema);

const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  // Local only by default: the server is never reachable from the network unless HOST says so.
  HOST: z.string().min(1).default('127.0.0.1'),
  PORT: z.coerce.number().int().positive().default(3000),
  // PostgreSQL connection (local Supabase: 127.0.0.1:54322).
  DATABASE_URL: z.string().min(1).refine((url) => /^postgres(ql)?:\/\//.test(url), 'must be a postgresql:// URL'),
  // Starts the job queue (pg-boss) with the server. Off in tests that do not need it.
  QUEUE_ENABLED: z.stringbool().default(true),
  // Seconds the AI waits after the last message of a customer before it answers (messages sent in a row are read together).
  CONVERSATION_TURN_DELAY_SECONDS: z.coerce.number().min(0).max(60).default(6),
  // WhatsApp (Meta). Without them the webhook answers 503: it never accepts a message it cannot verify.
  WHATSAPP_APP_SECRET: z.string().min(1).optional(),
  WHATSAPP_VERIFY_TOKEN: z.string().min(1).optional(),
  // Meta's Graph API (media download, sending). The base URL is the simulator's address in local and in tests.
  WHATSAPP_ACCESS_TOKEN: z.string().min(1).optional(),
  WHATSAPP_GRAPH_VERSION: z.string().regex(/^v[0-9]+\.[0-9]+$/).default('v23.0'),
  WHATSAPP_GRAPH_BASE_URL: z.url().default('https://graph.facebook.com'),
  // Supabase Storage (customers' voice notes and photos). Local values come from `npx supabase status`.
  SUPABASE_URL: z.url().optional(),
  SUPABASE_SECRET_KEY: z.string().min(1).optional(),
  // Cost of a WhatsApp message by Meta category, in USD for Morocco (copy them from Meta's rate card), and the exchange rate.
  // Example: {"marketing":0.05,"utility":0.01,"authentication":0.01}. Without them a paying message is recorded without its cost.
  WHATSAPP_RATES_USD: z
    .string()
    .transform((value, context) => {
      try {
        return z.record(z.string(), z.number().nonnegative()).parse(JSON.parse(value));
      } catch {
        context.addIssue({ code: 'custom', message: 'must be a JSON object of category → USD price' });
        return z.NEVER;
      }
    })
    .optional(),
  USD_TO_DH: z.coerce.number().positive().optional(),
  // OpenAI. Without a key the AI cannot answer (the agent escalates); normal tests never need one.
  OPENAI_API_KEY: z.string().min(1).optional(),
  AI_MODEL: z.string().min(1).default('gpt-4o-mini'),
  AI_TRANSCRIBE_MODEL: z.string().min(1).default('gpt-4o-mini-transcribe'),
  // 1536 dimensions, like the database column.
  AI_EMBEDDING_MODEL: z.string().min(1).default('text-embedding-3-small'),
  // Learned answers (the seller's « remember for all customers »): how close a question must be, and how many answers go in the prompt.
  KNOWLEDGE_MIN_SIMILARITY: z.coerce.number().min(0).max(1).default(0.35),
  KNOWLEDGE_MAX_RESULTS: z.coerce.number().int().min(1).max(10).default(4),
  // Most steps (model call + tools) the agent may take to write one answer.
  AI_MAX_STEPS: z.coerce.number().int().min(1).max(20).default(8),
  // Price of a model when it is not in the built-in table, or to correct one: USD per million tokens (or per minute of audio).
  // Example: {"gpt-4o-mini":{"input":0.15,"cachedInput":0.075,"output":0.6}}
  AI_PRICES_USD: z
    .string()
    .transform((value, context) => {
      try {
        return aiPricesSchema.parse(JSON.parse(value));
      } catch {
        context.addIssue({ code: 'custom', message: 'must be a JSON object of model → {input, cachedInput?, output?, perMinute?} prices in USD' });
        return z.NEVER;
      }
    })
    .optional(),
  // Addresses of the seller app allowed to call the API from a browser, comma-separated. Empty: any localhost in development, none in production.
  CORS_ORIGINS: z
    .string()
    .transform((value) => value.split(',').map((origin) => origin.trim()).filter(Boolean))
    .default([]),
  LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),
});

export type Env = z.infer<typeof envSchema>;

export class ConfigError extends Error {
  constructor(issues: string[]) {
    super(`Invalid environment: ${issues.join('; ')}`);
    this.name = 'ConfigError';
  }
}

/** Validates the environment once, at start-up: the server refuses to start with a missing or wrong variable. */
export function parseEnv(source: Record<string, string | undefined>): Env {
  const result = envSchema.safeParse(source);
  if (!result.success) {
    throw new ConfigError(result.error.issues.map((issue) => `${issue.path.join('.') || 'env'}: ${issue.message}`));
  }
  return result.data;
}
