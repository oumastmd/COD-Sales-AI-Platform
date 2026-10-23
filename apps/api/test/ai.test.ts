import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { BudgetExceededError } from '../src/modules/ai/ai-pricing.js';
import { ENV } from '../src/config/config.module.js';
import type { Env } from '../src/config/env.js';
import { AiRunsService } from '../src/modules/ai/ai-runs.service.js';
import { AiService } from '../src/modules/ai/ai.service.js';
import { BudgetService } from '../src/modules/ai/budget.service.js';
import { FakeAiProvider } from './support/fake-ai.js';
import { startBackend } from './support/app.js';

describe('AI foundations (fake model, local database)', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let fake: FakeAiProvider;
  let ai: AiService;
  let runs: AiRunsService;
  let conversationId: string;
  const db = () => backend.database.db;
  const shopId = () => backend.shop.shopId;

  beforeAll(async () => {
    backend = await startBackend({ providers: [] });
    // The service of the app, rebuilt on the fake provider (nothing goes to OpenAI).
    const env = backend.get<Env>(ENV);
    fake = new FakeAiProvider(env);
    ai = new AiService(env, fake, backend.get(BudgetService), backend.database, backend.get(AiRunsService));
    runs = backend.get(AiRunsService);
    const conversation = await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow();
    conversationId = conversation.id;
  });
  afterAll(async () => {
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await backend.stop();
  });
  beforeEach(async () => {
    fake.replies = [];
    fake.calls = [];
    await db().updateTable('conversations').set({ cost_dh: '0' }).where('id', '=', conversationId).execute();
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('daily_stats').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().updateTable('shop_settings').set({ monthly_budget_dh: '1500', budget_alert_percent: 80 }).where('shop_id', '=', shopId()).execute();
  });

  const today = () => db().selectFrom('daily_stats').selectAll().where('shop_id', '=', shopId()).executeTakeFirst();

  it('prices a call from the tokens, cached ones at the cached price', async () => {
    fake.replies.push({ text: 'Bonjour', usage: { input: 10_000, cached: 8_000, output: 500 } });
    const result = await ai.generateText({ shopId: shopId(), conversationId }, { prompt: 'salam' });
    expect(result.value.text).toBe('Bonjour');
    expect(result.usage).toEqual({ inputTokens: 10_000, cachedInputTokens: 8_000, outputTokens: 500 });
    // USD 0.0003 + 0.0006 + 0.0003 = 0.0012, at 10 DH per USD
    expect(result.costDh).toBeCloseTo(0.012, 6);
  });

  it('writes the run with its cost and adds it to the conversation and the day', async () => {
    fake.replies.push({ text: 'Bonjour', usage: { input: 10_000, cached: 8_000, output: 500 } });
    const call = await ai.generateText({ shopId: shopId(), conversationId }, { prompt: 'salam' });
    const id = await runs.record({
      shopId: shopId(), conversationId, purpose: 'agent', model: call.model, promptVersion: 'v1', usage: call.usage, costDh: call.costDh,
      tools: [{ name: 'check_stock', input: { variant: 'x' }, output: { stock: 3 } }], checkResult: 'passed', durationMs: call.durationMs,
    });
    const row = await db().selectFrom('ai_runs').selectAll().where('id', '=', id).executeTakeFirstOrThrow();
    expect(row).toMatchObject({ model: 'gpt-4o-mini', prompt_version: 'v1', sandbox: false, input_tokens: 10_000, cached_input_tokens: 8_000, output_tokens: 500, check_result: 'passed' });
    expect(Number(row.cost_dh)).toBeCloseTo(0.012, 5);
    expect(row.tools).toEqual([{ name: 'check_stock', input: { variant: 'x' }, output: { stock: 3 } }]);
    expect(Number((await today())?.ai_cost_dh)).toBeCloseTo(0.01, 2);
    const conversation = await db().selectFrom('conversations').select('cost_dh').where('id', '=', conversationId).executeTakeFirstOrThrow();
    expect(Number(conversation.cost_dh)).toBeCloseTo(0.012, 4);
  });

  it('does not count the sandbox in the costs of the shop', async () => {
    await runs.record({ shopId: shopId(), conversationId, purpose: 'agent', model: 'gpt-4o-mini', sandbox: true, usage: { inputTokens: 1, cachedInputTokens: 0, outputTokens: 1 }, costDh: 5 });
    expect(await today()).toBeUndefined();
    const conversation = await db().selectFrom('conversations').select('cost_dh').where('id', '=', conversationId).executeTakeFirstOrThrow();
    expect(Number(conversation.cost_dh)).toBe(0);
  });

  it('refuses the call when the month budget is used up, and lets the sandbox through', async () => {
    await db().updateTable('shop_settings').set({ monthly_budget_dh: '10' }).where('shop_id', '=', shopId()).execute();
    await runs.record({ shopId: shopId(), conversationId, purpose: 'agent', model: 'gpt-4o-mini', usage: { inputTokens: 1, cachedInputTokens: 0, outputTokens: 1 }, costDh: 10 });
    fake.replies.push({ text: 'ok', usage: { input: 1, output: 1 } });
    await expect(ai.generateText({ shopId: shopId(), conversationId }, { prompt: 'x' })).rejects.toBeInstanceOf(BudgetExceededError);
    expect(fake.calls).toHaveLength(0);
    await expect(ai.generateText({ shopId: shopId(), conversationId, sandbox: true }, { prompt: 'x' })).resolves.toBeDefined();
  });

  it('raises the budget alert once at the threshold, and once more when the budget is exceeded', async () => {
    await db().updateTable('shop_settings').set({ monthly_budget_dh: '10', budget_alert_percent: 80 }).where('shop_id', '=', shopId()).execute();
    const run = (costDh: number) => runs.record({ shopId: shopId(), conversationId, purpose: 'agent', model: 'gpt-4o-mini', usage: { inputTokens: 1, cachedInputTokens: 0, outputTokens: 1 }, costDh });
    const alerts = () => db().selectFrom('domain_events').select('payload').where('shop_id', '=', shopId()).where('type', '=', 'BudgetAlert').execute();
    await run(5);
    expect(await alerts()).toHaveLength(0);
    await run(3.5);
    await run(0.1);
    expect((await alerts()).map((e) => (e.payload as { level: string }).level)).toEqual(['alert']);
    await run(2);
    await run(1);
    expect((await alerts()).map((e) => (e.payload as { level: string }).level)).toEqual(['alert', 'exceeded']);
  });

  it('records an embedding call with its cost', async () => {
    const result = await ai.embed({ shopId: shopId() }, ['bague', 'collier']);
    expect(result.value).toHaveLength(2);
    // 10 tokens at USD 0.02 per million, 10 DH per USD
    expect(result.costDh).toBeCloseTo(0.000002, 8);
    const row = await db().selectFrom('ai_runs').selectAll().where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
    expect(row).toMatchObject({ purpose: 'embedding', model: 'text-embedding-3-small', input_tokens: 10 });
  });

  it('refuses a model without a price', async () => {
    expect(() => ai.costDh('mystery-model', { inputTokens: 1, cachedInputTokens: 0, outputTokens: 1 })).toThrow(/no price/);
  });
});
