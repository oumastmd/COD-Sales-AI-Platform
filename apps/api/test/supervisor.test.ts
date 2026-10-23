import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { DispatchEventsHandler } from '../src/events/dispatch-events.handler.js';
import { AiProvider } from '../src/modules/ai/ai-provider.js';
import { OrdersService } from '../src/modules/orders/orders.service.js';
import { AssessOrderHandler } from '../src/modules/supervisor/assess-order.handler.js';
import { SupervisorService } from '../src/modules/supervisor/supervisor.service.js';
import { startBackend } from './support/app.js';
import { FakeAiProvider } from './support/fake-ai.js';

describe('the supervisor in observation (fake model, local database)', () => {
  const fake = new FakeAiProvider();
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let supervisor: SupervisorService;
  let seq = 2000;
  const db = () => backend.database.db;
  const shopId = () => backend.shop.shopId;

  beforeAll(async () => {
    backend = await startBackend({ overrides: [{ provide: AiProvider, useValue: fake }] });
    supervisor = backend.get(SupervisorService);
  });
  afterAll(async () => {
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await backend.stop();
  });
  beforeEach(async () => {
    fake.replies = [];
    fake.calls = [];
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('agent_actions').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('agent_findings').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('orders').where('shop_id', '=', shopId()).execute();
    await db().updateTable('shop_settings').set({ monthly_budget_dh: '1500' }).where('shop_id', '=', shopId()).execute();
  });

  async function order(overrides: Partial<{ status: 'new' | 'to_validate' | 'delivered' | 'returned' | 'cancelled'; total: string; phone: string; name: string | null; address: string | null; customerId: string; sandbox: boolean; cityId: string | null }> = {}): Promise<string> {
    const city = overrides.cityId === null ? null : (await db().selectFrom('cities').select('id').where('shop_id', '=', shopId()).executeTakeFirst())?.id ?? null;
    return (
      await db()
        .insertInto('orders')
        .values({
          shop_id: shopId(),
          number: overrides.sandbox ? 10_000_000 + seq++ : seq++,
          customer_id: overrides.customerId ?? backend.shop.customerId,
          status: overrides.status ?? 'to_validate',
          recipient_name: overrides.name === undefined ? 'Khadija Elalami' : overrides.name,
          recipient_phone: overrides.phone ?? '+212662481973',
          address: overrides.address === undefined ? 'Hay Salam, bloc C, n° 14' : overrides.address,
          city_id: city,
          city_name: 'Agadir',
          subtotal_dh: overrides.total ?? '129',
          total_dh: overrides.total ?? '129',
          is_sandbox: overrides.sandbox ?? false,
        })
        .returning('id')
        .executeTakeFirstOrThrow()
    ).id;
  }
  const actions = () => db().selectFrom('agent_actions').selectAll().where('shop_id', '=', shopId()).execute();
  const findings = () => db().selectFrom('agent_findings').selectAll().where('shop_id', '=', shopId()).execute();

  beforeAll(async () => {
    await db().insertInto('cities').values({ shop_id: shopId(), name: 'Agadir', alt_names: [], fee_dh: '19', delivery_hours: 24, sort_order: 1 }).execute();
  });

  it('proposes to validate a plain order, with its reasons', async () => {
    const id = await order();
    const result = await supervisor.assessOrder(shopId(), id);
    expect(result).toMatchObject({ status: 'proposed', assessment: { level: 'low', score: 0 } });
    const [action] = await actions();
    expect(action).toMatchObject({ agent: 'supervisor', action_type: 'validate_order', target_type: 'order', target_id: id, autonomy: 'proposal', state: 'proposed', undoable_until: null });
    expect(action?.why).toEqual(['Risque faible (0/100)', 'Montant 129 DH, sous le seuil de 150 DH']);
    expect(await findings()).toEqual([]);
  });

  it('says so when the amount is above the seller\'s threshold, and follows the threshold she sets', async () => {
    const big = await order({ total: '218' });
    await supervisor.assessOrder(shopId(), big);
    expect((await actions())[0]?.why.at(-1)).toBe('Montant 218 DH, au-dessus du seuil de 150 DH');
    await db().updateTable('agent_policies').set({ max_amount_dh: '300' }).where('shop_id', '=', shopId()).where('action_type', '=', 'validate_order').execute();
    const other = await order({ total: '218', phone: '+212661000002' });
    await supervisor.assessOrder(shopId(), other);
    expect((await actions()).find((a) => a.target_id === other)?.why.at(-1)).toBe('Montant 218 DH, sous le seuil de 300 DH');
    await db().updateTable('agent_policies').set({ max_amount_dh: '150' }).where('shop_id', '=', shopId()).where('action_type', '=', 'validate_order').execute();
  });

  it('proposes with a warning for a medium risk', async () => {
    const past = await order({ status: 'returned', phone: '+212661000003' });
    const id = await order();
    expect(past).not.toBe(id);
    const result = await supervisor.assessOrder(shopId(), id);
    expect(result).toMatchObject({ status: 'proposed', assessment: { level: 'medium', score: 35 } });
    expect((await actions())[0]?.why.slice(0, 2)).toEqual(['Risque moyen (35/100) : à regarder avant de valider', '1 commande(s) précédente(s) retournée(s) ou sans réponse']);
  });

  it('warns, and proposes nothing, for a high risk', async () => {
    await order({ status: 'new' });
    const first = await order({ status: 'to_validate' });
    const duplicate = await order({ status: 'to_validate', address: 'Agadir' });
    const result = await supervisor.assessOrder(shopId(), duplicate);
    expect(result).toMatchObject({ status: 'alerted', assessment: { level: 'high' } });
    expect(first).not.toBe(duplicate);
    expect(await actions()).toEqual([]);
    const [finding] = await findings();
    expect(finding).toMatchObject({ kind: 'order_risk', severity: 'alert', status: 'open', target_id: duplicate });
    expect(finding?.why[0]).toMatch(/^Risque fort/);
    expect(finding?.why.join()).toContain('Commande semblable déjà ouverte');
  });

  it('assesses an order once', async () => {
    const id = await order();
    await supervisor.assessOrder(shopId(), id);
    expect(await supervisor.assessOrder(shopId(), id)).toEqual({ status: 'skipped', reason: 'already_assessed' });
    expect(await actions()).toHaveLength(1);
  });

  it('leaves alone a sandbox order, an order that is not to validate, and an unknown one', async () => {
    expect(await supervisor.assessOrder(shopId(), await order({ sandbox: true }))).toEqual({ status: 'skipped', reason: 'sandbox' });
    expect(await supervisor.assessOrder(shopId(), await order({ status: 'new' }))).toEqual({ status: 'skipped', reason: 'not_to_validate' });
    expect(await supervisor.assessOrder(shopId(), '00000000-0000-4000-8000-000000000000')).toEqual({ status: 'skipped', reason: 'not_found' });
  });

  describe('the tone of the conversation', () => {
    async function conversation(lines: string[]): Promise<void> {
      const c = await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow();
      let at = Date.parse('2026-10-23T10:00:00Z');
      for (const [index, body] of lines.entries()) {
        await db().insertInto('messages').values({ shop_id: shopId(), conversation_id: c.id, kind: 'text', sender: index % 2 === 0 ? 'customer' : 'ai', body, created_at: new Date((at += 1000)) }).execute();
      }
    }
    const talk = ['salam', 'Salam !', 'bghit nkhdem hadi', 'Wakha.', 'ila ma wslatnich f waqt ghadi n7it chikaya', 'Mfhoum.'];

    it('asks the AI only when the rules leave a doubt, and counts a tense conversation', async () => {
      await conversation(talk);
      fake.replies.push({ text: 'tendue', usage: { input: 200, output: 2 } });
      const id = await order({ name: 'Khadija' });
      const result = await supervisor.assessOrder(shopId(), id);
      expect(result).toMatchObject({ status: 'proposed', assessment: { score: 25, level: 'medium' } });
      expect((result as { assessment: { reasons: string[] } }).assessment.reasons).toContain('Conversation tendue');
      expect(fake.calls).toHaveLength(1);
      const run = await db().selectFrom('ai_runs').select(['purpose', 'prompt_version']).where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
      expect(run).toEqual({ purpose: 'supervisor', prompt_version: 'tone-v1' });
    });

    it('does not ask for a plain order, nor when the budget is used up', async () => {
      await conversation(talk);
      await supervisor.assessOrder(shopId(), await order());
      expect(fake.calls).toHaveLength(0);
      await db().updateTable('shop_settings').set({ monthly_budget_dh: '0' }).where('shop_id', '=', shopId()).execute();
      const doubtful = await order({ name: 'Khadija', phone: '+212661000009' });
      expect(await supervisor.assessOrder(shopId(), doubtful)).toMatchObject({ status: 'proposed', assessment: { score: 10 } });
      expect(fake.calls).toHaveLength(0);
    });
  });

  describe('what the seller does next', () => {
    /** The order reaches « À valider » by the real command; events are delivered as the queue would. */
    async function reachToValidate(options: Parameters<typeof order>[0] = {}): Promise<string> {
      const id = await order({ ...options, status: 'new' });
      await backend.get(OrdersService).changeOrderStatus({ shopId: shopId(), orderId: id, actor: 'sales_agent', to: 'to_validate' });
      await backend.get(DispatchEventsHandler).handle();
      await backend.get(AssessOrderHandler).handle({ shopId: shopId(), orderId: id });
      return id;
    }
    const seller = async (id: string, to: 'confirmed' | 'cancelled') => {
      const orders = backend.get(OrdersService);
      if (to === 'confirmed') await orders.validateOrder({ shopId: shopId(), orderId: id, actor: 'seller' });
      else await orders.cancelOrder({ shopId: shopId(), orderId: id, actor: 'seller', reason: 'client injoignable' });
      await backend.get(DispatchEventsHandler).handle();
    };

    it('records agreement when she validates, disagreement when she cancels', async () => {
      const a = await reachToValidate({ phone: '+212661000011' });
      const b = await reachToValidate({ phone: '+212661000012' });
      const c = await reachToValidate({ phone: '+212661000013' });
      expect((await actions()).map((x) => x.state)).toEqual(['proposed', 'proposed', 'proposed']);
      expect(await supervisor.agreementRate(shopId())).toEqual({ proposals: 3, agreed: 0, disagreed: 0, pending: 3, rate: null });
      await seller(a, 'confirmed');
      await seller(b, 'cancelled');
      const states = Object.fromEntries((await actions()).map((x) => [x.target_id, x.state]));
      expect(states).toEqual({ [a]: 'executed', [b]: 'rejected', [c]: 'proposed' });
      expect(await supervisor.agreementRate(shopId())).toEqual({ proposals: 3, agreed: 1, disagreed: 1, pending: 1, rate: 0.5 });
    });

    it('closes the warning once she has dealt with the order', async () => {
      await order({ status: 'to_validate', phone: '+212661000021' });
      const risky = await reachToValidate({ phone: '+212661000021', address: 'Agadir' });
      expect((await findings())[0]).toMatchObject({ status: 'open', target_id: risky });
      await seller(risky, 'cancelled');
      expect((await findings())[0]?.status).toBe('resolved');
    });

    it('changes no order by itself', async () => {
      const id = await reachToValidate({ phone: '+212661000031' });
      const row = await db().selectFrom('orders').select('status').where('id', '=', id).executeTakeFirstOrThrow();
      expect(row.status).toBe('to_validate');
      const events = await db().selectFrom('domain_events').select(['type', 'actor']).where('shop_id', '=', shopId()).where('type', 'like', 'Supervisor%').execute();
      expect(events).toEqual([{ type: 'SupervisorProposed', actor: 'supervisor' }]);
    });

    it('does not react to its own events', async () => {
      const id = await reachToValidate({ phone: '+212661000041' });
      await backend.get(DispatchEventsHandler).handle();
      expect(await actions()).toHaveLength(1);
      expect(id).toBeTruthy();
    });
  });

  describe('the demo shop', () => {
    const DEMO_SHOP = '2a7580a3-8fcd-5cc1-8872-7365679750d3';
    it('gives every order waiting for validation a proposal or a warning with its reasons, and changes none', async () => {
      const waiting = await db().selectFrom('orders').select(['id', 'number', 'status']).where('shop_id', '=', DEMO_SHOP).where('status', '=', 'to_validate').execute();
      expect(waiting.length).toBeGreaterThan(0);
      // The rules alone: no AI call (it would write cost lines on the demo shop's days).
      const budget = (await db().selectFrom('shop_settings').select('monthly_budget_dh').where('shop_id', '=', DEMO_SHOP).executeTakeFirstOrThrow()).monthly_budget_dh;
      await db().updateTable('shop_settings').set({ monthly_budget_dh: '0' }).where('shop_id', '=', DEMO_SHOP).execute();
      try {
        expect(await supervisor.assessPending(DEMO_SHOP)).toBe(waiting.length);
        const proposals = await db().selectFrom('agent_actions').select(['target_id', 'why', 'autonomy', 'state']).where('shop_id', '=', DEMO_SHOP).execute();
        const warnings = await db().selectFrom('agent_findings').select(['target_id', 'why']).where('shop_id', '=', DEMO_SHOP).execute();
        for (const o of waiting) {
          const found = [...proposals, ...warnings].find((x) => x.target_id === o.id);
          expect(found, `order #${o.number}`).toBeDefined();
          expect(found?.why.length).toBeGreaterThan(1);
        }
        expect(proposals.every((p) => p.autonomy === 'proposal' && p.state === 'proposed')).toBe(true);
        const after = await db().selectFrom('orders').select(['id', 'status']).where('shop_id', '=', DEMO_SHOP).where('status', '=', 'to_validate').execute();
        expect(after.map((o) => o.id).sort()).toEqual(waiting.map((o) => o.id).sort());
        expect(await supervisor.assessPending(DEMO_SHOP)).toBe(0);
      } finally {
        await db().updateTable('shop_settings').set({ monthly_budget_dh: budget }).where('shop_id', '=', DEMO_SHOP).execute();
        await db().deleteFrom('agent_actions').where('shop_id', '=', DEMO_SHOP).execute();
        await db().deleteFrom('agent_findings').where('shop_id', '=', DEMO_SHOP).execute();
        await db().deleteFrom('domain_events').where('shop_id', '=', DEMO_SHOP).where('type', 'like', 'Supervisor%').execute();
        await db().deleteFrom('ai_runs').where('shop_id', '=', DEMO_SHOP).where('purpose', '=', 'supervisor').execute();
      }
    });
  });
});
