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
    await db().insertInto('banned_phrases').values({ shop_id: shopId(), phrase: 'or massif' }).execute();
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
    fake.beforeReply = undefined;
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

  it('hands over to the seller itself when she asks for an exchange and the model does not', async () => {
    await say('customer', 'Bonjour, je voudrais échanger ma bague contre une autre taille');
    fake.replies.push({ text: 'Une vendeuse va s’en occuper.', usage: { input: 3000, cached: 0, output: 12 } });
    const outcome = await agent.runTurn(shopId(), conversationId, NOON);
    expect(outcome.status).toBe('replied');
    if (outcome.status !== 'replied') return;
    expect(outcome.draft.state.handoff).toMatchObject({ kind: 'exchange' });
    const rows = await db().selectFrom('human_requests').select(['kind', 'status']).where('shop_id', '=', shopId()).execute();
    expect(rows).toEqual([{ kind: 'exchange', status: 'open' }]);
  });

  it('asks the seller itself when the model says « je vérifie » without calling escalate', async () => {
    await say('customer', 'Vous livrez le dimanche ?');
    fake.replies.push({ text: 'Je vérifie et je reviens vers vous.', usage: { input: 3000, cached: 0, output: 12 } });
    const outcome = await agent.runTurn(shopId(), conversationId, NOON);
    expect(outcome.status).toBe('replied');
    if (outcome.status !== 'replied') return;
    expect(outcome.draft.state.escalation).toMatchObject({ reason: 'unknown' });
    const rows = await db().selectFrom('escalations').select(['reason', 'question', 'status']).where('shop_id', '=', shopId()).execute();
    expect(rows).toEqual([{ reason: 'unknown', question: 'Vous livrez le dimanche ?', status: 'open' }]);
  });

  it('queues the order summary itself when the model completes the order and forgets to ask for it', async () => {
    await say('customer', 'bghit bague soleil doré 54, smiyti Karim Alaoui, 0663000003, hay salam rue 5, agadir');
    fake.replies.push(
      { toolCalls: [{ name: 'upsert_order_draft', input: { items: [{ variant, quantity: 1 }], recipient_name: 'Karim Alaoui', recipient_phone: '0663000003', city_text: 'agadir', address: 'Hay Salam rue 5' } }], usage: { input: 3000, cached: 0, output: 40 } },
      { text: 'Voici le récapitulatif.', usage: { input: 3100, cached: 2900, output: 10 } },
    );
    const outcome = await agent.runTurn(shopId(), conversationId, NOON);
    expect(outcome.status).toBe('replied');
    if (outcome.status !== 'replied') return;
    expect(outcome.draft.state.recap).not.toBeNull();
    expect(outcome.draft.state.recap).toMatchObject({ total: '118 DH', question: 'Wach nconfirmi lik ?' });
  });

  it('answers a burst of three messages with one reply, using the tools', async () => {
    await say('customer', 'salam');
    await say('customer', 'bghit bague soleil');
    await say('customer', 'b9addach l livraison l agadir ?');
    fake.replies.push(
      { toolCalls: [{ name: 'get_delivery_fee', input: { city_text: 'agadir' } }, { name: 'check_stock', input: { variant } }], usage: { input: 3000, cached: 0, output: 40 } },
      { text: 'Salam ! Bague Soleil b 99 DH w livraison l Agadir b 19 DH.', usage: { input: 3100, cached: 2900, output: 30 } },
    );
    const outcome = await agent.runTurn(shopId(), conversationId, NOON);
    expect(outcome.status).toBe('replied');
    if (outcome.status !== 'replied') return;
    expect(outcome.draft.text).toBe('Salam ! Bague Soleil b 99 DH w livraison l Agadir b 19 DH.');
    // The two tools run side by side: the order they finish in does not matter.
    expect(outcome.draft.state.calls.map((c) => c.name).sort()).toEqual(['check_stock', 'get_delivery_fee']);
    expect(outcome.draft.usage).toEqual({ inputTokens: 6100, cachedInputTokens: 2900, outputTokens: 70 });
    // The three messages were read together, in one model call sequence (two steps: tools, then the reply).
    expect(fake.calls).toHaveLength(2);
    expect(JSON.stringify(fake.calls[0])).toContain('bghit bague soleil');
    expect(JSON.stringify(fake.calls[0])).toContain('b9addach l livraison');
    const run = await db().selectFrom('ai_runs').selectAll().where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
    expect(run).toMatchObject({ check_result: 'passed', purpose: 'agent', prompt_version: 'v1.3', sandbox: false, conversation_id: conversationId, input_tokens: 6100, cached_input_tokens: 2900 });
    expect((run.tools as { name: string }[]).map((t) => t.name)).toEqual(['get_delivery_fee', 'check_stock']);
    expect(Number(run.cost_dh)).toBeGreaterThan(0);
    expect(await events('AgentReplySent')).toHaveLength(1);
    // The claim is released.
    const row = await db().selectFrom('conversations').select('agent_turn_claimed_at').where('id', '=', conversationId).executeTakeFirstOrThrow();
    expect(row.agent_turn_claimed_at).toBeNull();
  });

  describe('the check before sending', () => {
    const burst = async () => {
      await say('customer', 'salam');
      await say('customer', 'chhal taman dyal bague soleil ?');
    };

    it('asks for one corrected reply when the first one invents an amount, and says why', async () => {
      await burst();
      fake.replies.push(
        { text: 'Salam ! Bague Soleil b 129 DH, ghir lyouma.', usage: { input: 3000, output: 20 } },
        { text: 'Salam ! Bague Soleil b 99 DH.', usage: { input: 3100, output: 15 } },
      );
      const outcome = await agent.runTurn(shopId(), conversationId, NOON);
      expect(outcome.status).toBe('replied');
      if (outcome.status !== 'replied') return;
      expect(outcome.draft.text).toBe('Salam ! Bague Soleil b 99 DH.');
      expect(outcome.draft.check.result).toBe('retried');
      expect(outcome.draft.usage.inputTokens).toBe(6100);
      expect(fake.calls).toHaveLength(2);
      expect(JSON.stringify(fake.calls[1])).toContain('Contrôle automatique');
      expect(JSON.stringify(fake.calls[1])).toContain('129');
      const run = await db().selectFrom('ai_runs').select(['check_result', 'input_tokens']).where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
      expect(run).toEqual({ check_result: 'retried', input_tokens: 6100 });
      expect(await events('AgentReplyBlocked')).toHaveLength(0);
    });

    it('blocks a reply refused twice: waiting message to the customer, question to the seller', async () => {
      await burst();
      fake.replies.push(
        { text: 'Salam ! Bijoux en or massif b 99 DH.', usage: { input: 3000, output: 20 } },
        { text: 'Salam ! Wah, dahab massif... or massif 100 %.', usage: { input: 3100, output: 20 } },
      );
      const outcome = await agent.runTurn(shopId(), conversationId, NOON);
      expect(outcome.status).toBe('replied');
      if (outcome.status !== 'replied') return;
      expect(outcome.draft.check.result).toBe('blocked');
      expect(outcome.draft.text).toBe('Chwiya afak, ghadi nt2ekked w nrje3 lik f aqrab wa9t.');
      expect(outcome.draft.blockedText).toContain('or massif');
      const escalation = await db().selectFrom('escalations').selectAll().where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
      expect(escalation).toMatchObject({ reason: 'blocked', blocked_phrase: 'or massif', status: 'open' });
      expect(escalation.blocked_draft).toContain('or massif');
      expect((await db().selectFrom('conversations').select('mode').where('id', '=', conversationId).executeTakeFirstOrThrow()).mode).toBe('waiting');
      const line = await db().selectFrom('messages').select('payload').where('conversation_id', '=', conversationId).where('system_event', '=', 'reply_blocked').executeTakeFirstOrThrow();
      expect(line.payload).toMatchObject({ word: 'or massif' });
      const run = await db().selectFrom('ai_runs').select(['check_result', 'check_detail']).where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
      expect(run.check_result).toBe('blocked');
      expect(JSON.stringify(run.check_detail)).toContain('or massif');
      expect((await events('AgentReplyBlocked')).map((e) => e.payload)).toEqual([{ reason: 'check', rules: ['banned_phrase'] }]);
      expect(await events('AgentReplySent')).toHaveLength(0);
    });

    it('answers in Arabic letters to a customer who writes in Arabic letters, and waits in Arabic when blocked', async () => {
      await say('customer', 'سلام بغيت خاتم');
      fake.replies.push({ text: 'Salam ! Bague Soleil b 99 DH.', usage: { input: 100, output: 5 } }, { text: 'Hello, the ring is 99 DH.', usage: { input: 100, output: 5 } });
      const outcome = await agent.runTurn(shopId(), conversationId, NOON);
      expect(outcome.status === 'replied' && outcome.draft.check.result).toBe('blocked');
      expect(outcome.status === 'replied' && outcome.draft.text).toMatch(/[\u0600-\u06FF]/);
    });

    it('does not accept an empty reply with nothing to send', async () => {
      await burst();
      fake.replies.push({ text: '', usage: { input: 100, output: 1 } }, { text: 'Salam ! Bague Soleil b 99 DH.', usage: { input: 100, output: 5 } });
      const outcome = await agent.runTurn(shopId(), conversationId, NOON);
      expect(outcome.status === 'replied' && outcome.draft.check.result).toBe('retried');
    });
  });

  it('drops a reply when the customer wrote again meanwhile, and the next turn answers everything', async () => {
    await say('customer', 'salam');
    fake.beforeReply = async () => {
      fake.beforeReply = undefined;
      await say('customer', 'wach kayn bague b dahab ?');
    };
    fake.replies.push({ text: 'Salam ! Kifach n3awnek ?', usage: { input: 100, output: 5 } });
    const first = await agent.runTurn(shopId(), conversationId, NOON);
    expect(first.status === 'replied' && first.superseded).toBe(true);
    expect(await db().selectFrom('messages').select('id').where('conversation_id', '=', conversationId).where('sender', '=', 'ai').execute()).toHaveLength(0);
    expect((await events('AgentReplyBlocked')).map((e) => e.payload)).toEqual([{ reason: 'superseded' }]);
    const run = await db().selectFrom('ai_runs').select('check_detail').where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
    expect(run.check_detail).toMatchObject({ superseded: true });

    fake.replies.push({ text: 'Salam ! Wah kayn bague b dahab.', usage: { input: 100, output: 5 } });
    const second = await agent.runTurn(shopId(), conversationId, NOON);
    expect(second.status === 'replied' && second.superseded).toBe(false);
    expect(JSON.stringify(fake.calls.at(-1))).toContain('wach kayn bague b dahab');
    const stored = await db().selectFrom('messages').select(['body', 'sender']).where('conversation_id', '=', conversationId).where('sender', '=', 'ai').execute();
    expect(stored).toEqual([{ body: 'Salam ! Wah kayn bague b dahab.', sender: 'ai' }]);
  });

  it('answers once: a replayed turn finds the customer already answered', async () => {
    await say('customer', 'salam');
    fake.replies.push({ text: 'Salam ! Kifach n3awnek ?', usage: { input: 100, output: 5 } });
    expect((await agent.runTurn(shopId(), conversationId, NOON)).status).toBe('replied');
    expect(await agent.runTurn(shopId(), conversationId, NOON)).toEqual({ status: 'skipped', reason: 'nothing_to_answer' });
    expect(fake.calls).toHaveLength(1);
    expect(await db().selectFrom('messages').select('id').where('conversation_id', '=', conversationId).where('sender', '=', 'ai').execute()).toHaveLength(1);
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
    await say('ai', 'Salam, kifach n3awnek ?');
    expect(await agent.runTurn(shopId(), conversationId, NOON)).toEqual({ status: 'skipped', reason: 'nothing_to_answer' });
    await say('seller', 'Je prends la main');
    expect(await agent.runTurn(shopId(), conversationId, NOON)).toEqual({ status: 'skipped', reason: 'nothing_to_answer' });
    expect(fake.calls).toHaveLength(0);
  });

  it('does not run two turns at once on the same conversation', async () => {
    await say('customer', 'salam');
    fake.replies.push({ text: 'Salam !', usage: { input: 100, output: 5 } }, { text: 'Salam encore !', usage: { input: 100, output: 5 } });
    const [a, b] = await Promise.all([agent.runTurn(shopId(), conversationId, NOON), agent.runTurn(shopId(), conversationId, NOON)]);
    expect([a.status, b.status].sort()).toEqual(['replied', 'skipped']);
    expect([a, b].find((o) => o.status === 'skipped')).toEqual({ status: 'skipped', reason: 'turn_in_progress' });
    expect(fake.calls).toHaveLength(1);
  });

  it('takes a claim left by a crash after 5 minutes', async () => {
    await say('customer', 'salam');
    await db().updateTable('conversations').set({ agent_turn_claimed_at: new Date(Date.now() - 6 * 60_000) }).where('id', '=', conversationId).execute();
    fake.replies.push({ text: 'Salam !', usage: { input: 100, output: 5 } });
    expect((await agent.runTurn(shopId(), conversationId, NOON)).status).toBe('replied');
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
    expect(outcome.status).toBe('replied');
    const run = await db().selectFrom('ai_runs').select(['sandbox', 'cost_dh']).where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
    expect(run.sandbox).toBe(true);
    expect(Number(run.cost_dh)).toBeGreaterThan(0);
    expect(await db().selectFrom('daily_stats').select('ai_cost_dh').where('shop_id', '=', shopId()).executeTakeFirst()).toBeUndefined();
  });
});
