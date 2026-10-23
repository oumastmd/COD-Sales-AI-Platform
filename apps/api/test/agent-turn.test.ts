import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { AiProvider } from '../src/modules/ai/ai-provider.js';
import { variantRef } from '../src/modules/catalog/refs.js';
import { SalesAgentService } from '../src/modules/sales-agent/sales-agent.service.js';
import { startBackend } from './support/app.js';
import { FakeAiProvider } from './support/fake-ai.js';

const NOON = new Date('2026-10-23T12:00:00Z');

describe('a turn of the sales agent (fake model, local database)', () => {
  const fake = new FakeAiProvider();
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let agent: SalesAgentService;
  let conversationId: string;
  let variant: string;
  const db = () => backend.database.db;
  const shopId = () => backend.shop.shopId;
  let clock = Date.parse('2026-10-23T11:00:00Z');

  beforeAll(async () => {
    backend = await startBackend({ overrides: [{ provide: AiProvider, useValue: fake }] });
    agent = backend.get(SalesAgentService);
    const product = await db().insertInto('products').values({ shop_id: shopId(), name: 'Bague Soleil', category: 'ring', price_dh: '99', sort_order: 1 }).returning('id').executeTakeFirstOrThrow();
    const v = await db().insertInto('variants').values({ shop_id: shopId(), product_id: product.id, metal: 'gold', size_label: '54', stock: 5 }).returning('id').executeTakeFirstOrThrow();
    variant = variantRef(v.id);
    await db().insertInto('cities').values({ shop_id: shopId(), name: 'Agadir', alt_names: ['agadir'], fee_dh: '19', delivery_hours: 24, sort_order: 1 }).execute();
  });
  afterAll(async () => {
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('escalations').where('shop_id', '=', shopId()).execute();
    // A run is append-only: it must go before its conversation (the foreign key would have to update it).
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await backend.stop();
  });
  beforeEach(async () => {
    fake.replies = [];
    fake.calls = [];
    await db().deleteFrom('escalations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('daily_stats').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await db().updateTable('shop_settings').set({ ai_paused: false, monthly_budget_dh: '1500' }).where('shop_id', '=', shopId()).execute();
    conversationId = (await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow()).id;
  });

  const say = (sender: 'customer' | 'ai' | 'seller', body: string) =>
    db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'text', sender, body, created_at: new Date((clock += 1000)) }).execute();
  const events = (type: string) => db().selectFrom('domain_events').select('payload').where('shop_id', '=', shopId()).where('type', '=', type).execute();

  it('answers a burst of three messages with one reply, using the tools', async () => {
    await say('customer', 'salam');
    await say('customer', 'bghit bague soleil');
    await say('customer', 'b9addach l livraison l agadir ?');
    fake.replies.push(
      { toolCalls: [{ name: 'get_delivery_fee', input: { city_text: 'agadir' } }, { name: 'check_stock', input: { variant } }], usage: { input: 3000, cached: 0, output: 40 } },
      { text: 'Salam ! La bague Soleil est à 99 DH et la livraison à Agadir 19 DH.', usage: { input: 3100, cached: 2900, output: 30 } },
    );
    const outcome = await agent.runTurn(shopId(), conversationId, NOON);
    expect(outcome.status).toBe('drafted');
    if (outcome.status !== 'drafted') return;
    expect(outcome.draft.text).toBe('Salam ! La bague Soleil est à 99 DH et la livraison à Agadir 19 DH.');
    expect(outcome.draft.state.calls.map((c) => c.name)).toEqual(['get_delivery_fee', 'check_stock']);
    expect(outcome.draft.usage).toEqual({ inputTokens: 6100, cachedInputTokens: 2900, outputTokens: 70 });
    // The three messages were read together, in one model call sequence (two steps: tools, then the reply).
    expect(fake.calls).toHaveLength(2);
    expect(JSON.stringify(fake.calls[0])).toContain('bghit bague soleil');
    expect(JSON.stringify(fake.calls[0])).toContain('b9addach l livraison');
    const run = await db().selectFrom('ai_runs').selectAll().where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
    expect(run).toMatchObject({ purpose: 'agent', prompt_version: 'v1', sandbox: false, conversation_id: conversationId, input_tokens: 6100, cached_input_tokens: 2900 });
    expect((run.tools as { name: string }[]).map((t) => t.name)).toEqual(['get_delivery_fee', 'check_stock']);
    expect(Number(run.cost_dh)).toBeGreaterThan(0);
    expect(await events('AgentReplyDrafted')).toHaveLength(1);
    // The claim is released.
    const row = await db().selectFrom('conversations').select('agent_turn_claimed_at').where('id', '=', conversationId).executeTakeFirstOrThrow();
    expect(row.agent_turn_claimed_at).toBeNull();
  });

  it('says nothing when the AI is paused, or the seller has the conversation', async () => {
    await say('customer', 'salam');
    await db().updateTable('shop_settings').set({ ai_paused: true }).where('shop_id', '=', shopId()).execute();
    expect(await agent.runTurn(shopId(), conversationId, NOON)).toEqual({ status: 'skipped', reason: 'ai_paused' });
    await db().updateTable('shop_settings').set({ ai_paused: false }).where('shop_id', '=', shopId()).execute();
    for (const mode of ['seller', 'waiting', 'to_handle'] as const) {
      await db().updateTable('conversations').set({ mode }).where('id', '=', conversationId).execute();
      expect(await agent.runTurn(shopId(), conversationId, NOON)).toEqual({ status: 'skipped', reason: 'not_ai_mode' });
    }
    expect(fake.calls).toHaveLength(0);
  });

  it('says nothing when the last word is not the customer\'s', async () => {
    await say('customer', 'salam');
    await say('ai', 'Salam, kifach nعawnek ?');
    expect(await agent.runTurn(shopId(), conversationId, NOON)).toEqual({ status: 'skipped', reason: 'nothing_to_answer' });
    await say('seller', 'Je prends la main');
    expect(await agent.runTurn(shopId(), conversationId, NOON)).toEqual({ status: 'skipped', reason: 'nothing_to_answer' });
    expect(fake.calls).toHaveLength(0);
  });

  it('does not run two turns at once on the same conversation', async () => {
    await say('customer', 'salam');
    fake.replies.push({ text: 'Salam !', usage: { input: 100, output: 5 } }, { text: 'Salam encore !', usage: { input: 100, output: 5 } });
    const [a, b] = await Promise.all([agent.runTurn(shopId(), conversationId, NOON), agent.runTurn(shopId(), conversationId, NOON)]);
    expect([a.status, b.status].sort()).toEqual(['drafted', 'skipped']);
    expect([a, b].find((o) => o.status === 'skipped')).toEqual({ status: 'skipped', reason: 'turn_in_progress' });
    expect(fake.calls).toHaveLength(1);
  });

  it('takes a claim left by a crash after 5 minutes', async () => {
    await say('customer', 'salam');
    await db().updateTable('conversations').set({ agent_turn_claimed_at: new Date(Date.now() - 6 * 60_000) }).where('id', '=', conversationId).execute();
    fake.replies.push({ text: 'Salam !', usage: { input: 100, output: 5 } });
    expect((await agent.runTurn(shopId(), conversationId, NOON)).status).toBe('drafted');
  });

  it('stops and asks the seller when the monthly budget is used up, once', async () => {
    await say('customer', 'salam');
    await db().updateTable('shop_settings').set({ monthly_budget_dh: '0' }).where('shop_id', '=', shopId()).execute();
    expect(await agent.runTurn(shopId(), conversationId, NOON)).toEqual({ status: 'skipped', reason: 'budget_exceeded' });
    expect(fake.calls).toHaveLength(0);
    const escalations = await db().selectFrom('escalations').selectAll().where('shop_id', '=', shopId()).execute();
    expect(escalations).toHaveLength(1);
    expect(escalations[0]?.question_fr).toMatch(/budget/);
    expect((await events('AgentReplyBlocked')).map((e) => e.payload)).toEqual([{ reason: 'budget_exceeded' }]);
    // The conversation now waits for the seller: the next message does not start another turn.
    await say('customer', 'wach kayn chi jdid ?');
    expect(await agent.runTurn(shopId(), conversationId, NOON)).toEqual({ status: 'skipped', reason: 'not_ai_mode' });
  });

  it('runs in the sandbox without counting in the costs of the shop', async () => {
    await db().updateTable('conversations').set({ is_sandbox: true }).where('id', '=', conversationId).execute();
    await say('customer', 'salam');
    fake.replies.push({ text: 'Salam !', usage: { input: 1000, output: 5 } });
    const outcome = await agent.runTurn(shopId(), conversationId, NOON);
    expect(outcome.status).toBe('drafted');
    const run = await db().selectFrom('ai_runs').select(['sandbox', 'cost_dh']).where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
    expect(run.sandbox).toBe(true);
    expect(Number(run.cost_dh)).toBeGreaterThan(0);
    expect(await db().selectFrom('daily_stats').select('ai_cost_dh').where('shop_id', '=', shopId()).executeTakeFirst()).toBeUndefined();
  });
});
