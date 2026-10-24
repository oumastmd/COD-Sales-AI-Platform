import type { ToolSet } from 'ai';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { variantRef } from '../src/modules/catalog/refs.js';
import { SalesContextService } from '../src/modules/sales-agent/context/sales-context.service.js';
import { SalesToolsFactory } from '../src/modules/sales-agent/tools/sales-tools.factory.js';
import { TurnState } from '../src/modules/sales-agent/tools/turn-state.js';
import { startBackend } from './support/app.js';

const NOON = new Date('2026-10-23T12:00:00Z');
const TODAY = '2026-10-23';

describe('the tools of the sales agent (local database)', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let conversationId: string;
  let ring: string; // variant refs
  let outOfStock: string;
  let noPhoto: string;
  let set: string;
  const db = () => backend.database.db;
  const shopId = () => backend.shop.shopId;

  beforeAll(async () => {
    backend = await startBackend();
    const sid = shopId();
    const mk = async (name: string, category: 'ring' | 'jewelry_set', price: string, extra: { video?: string } = {}) =>
      db().insertInto('products').values({ shop_id: sid, name, category, price_dh: price, sort_order: 1, video_path: extra.video ?? null }).returning('id').executeTakeFirstOrThrow();
    const soleil = await mk('Bague Soleil', 'ring', '99', { video: `${sid}/videos/soleil.mp4` });
    const lune = await mk('Parure Lune', 'jewelry_set', '199');
    const variant = (product: string, metal: 'gold' | 'silver', size: string | null, stock: number, photo: string | null) =>
      db().insertInto('variants').values({ shop_id: sid, product_id: product, metal, size_label: size, stock, photo_path: photo }).returning('id').executeTakeFirstOrThrow();
    ring = variantRef((await variant(soleil.id, 'gold', '54', 5, `${sid}/photos/soleil-or-54.jpg`)).id);
    outOfStock = variantRef((await variant(soleil.id, 'silver', '54', 0, `${sid}/photos/soleil-arg-54.jpg`)).id);
    noPhoto = variantRef((await variant(soleil.id, 'silver', '56', 1, null)).id);
    set = variantRef((await variant(lune.id, 'gold', null, 3, `${sid}/photos/lune.jpg`)).id);
    await db().insertInto('cities').values([
      { shop_id: sid, name: 'Agadir', alt_names: ['agadir', 'gadir', 'أكادير'], fee_dh: '19', delivery_hours: 24, sort_order: 1 },
      { shop_id: sid, name: 'Laâyoune', alt_names: [], fee_dh: '60', delivery_hours: 96, served: false, sort_order: 2 },
    ]).execute();
    await db().insertInto('offers').values({ shop_id: sid, name: '2 pièces = livraison gratuite', kind: 'free_shipping', starts_on: '2026-10-01', ends_on: '2026-10-31', min_quantity: 2 }).execute();
  });
  afterAll(async () => {
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('escalations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('human_requests').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await backend.stop();
  });
  beforeEach(async () => {
    await db().updateTable('conversations').set({ active_order_id: null }).where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('escalations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('human_requests').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('orders').where('shop_id', '=', shopId()).execute();
    await db().updateTable('shops').set({ last_order_number: 0 }).where('id', '=', shopId()).execute();
    const conversation = await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow();
    conversationId = conversation.id;
    // The city guard: the tools only accept a city the customer wrote herself.
    await db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'text', sender: 'customer', body: 'Salam, livraison à Agadir, agadir, gadir, أكادير, Ouarzazate, Laayoune, Kenitra ?', created_at: new Date('2026-10-01T09:00:00Z') }).execute();
    await db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'text', sender: 'ai', body: 'Bonjour !', created_at: new Date('2026-10-01T09:00:05Z') }).execute();
  });

  /** A fresh turn: its state, and the tools bound to it. */
  async function turn() {
    const context = await backend.get(SalesContextService).build(db(), shopId(), conversationId, { now: NOON });
    const state = new TurnState(shopId(), conversationId, context, TODAY);
    const tools: ToolSet = backend.get(SalesToolsFactory).forTurn(state);
    const call = async (name: string, input: object): Promise<any> => (tools[name] as any).execute(input, { toolCallId: 't', messages: [] });
    return { state, call };
  }
  const say = (sender: 'customer' | 'ai', body: string, at = new Date()) =>
    db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'text', sender, body, created_at: at }).execute();

  describe('check_stock', () => {
    it('reports the real stock', async () => {
      const { call } = await turn();
      expect(await call('check_stock', { variant: ring })).toMatchObject({ ok: true, product: 'Bague Soleil', finish: 'Doré', size: '54', inStock: true, stock: 5, lowStock: false });
      expect(await call('check_stock', { variant: noPhoto })).toMatchObject({ stock: 1, lowStock: true });
      expect(await call('check_stock', { variant: outOfStock })).toMatchObject({ inStock: false, stock: 0, lowStock: false });
      expect(await call('check_stock', { variant: 'v_00000000' })).toEqual({ ok: false, error: 'unknown_variant' });
    });
  });

  describe('get_delivery_fee', () => {
    it('knows Agadir however it is written', async () => {
      const { call } = await turn();
      for (const text of ['agadir', 'Gadir', 'اكادير', 'ana f agadir']) {
        expect(await call('get_delivery_fee', { city_text: text })).toMatchObject({ status: 'found', city: 'Agadir', feeDh: 19, deliveryHours: 24 });
      }
    });
    it('sends an unknown or unserved city to the seller, with no fee', async () => {
      const { call } = await turn();
      const unknown = await call('get_delivery_fee', { city_text: 'Ouarzazate' });
      expect(unknown).toMatchObject({ status: 'unknown' });
      expect(unknown).not.toHaveProperty('feeDh');
      const unserved = await call('get_delivery_fee', { city_text: 'Laayoune' });
      expect(unserved).toMatchObject({ status: 'not_served', city: 'Laâyoune' });
      expect(unserved).not.toHaveProperty('feeDh');
    });
  });

  describe('compute_total', () => {
    it('adds prices, offers and delivery, and remembers the amounts it produced', async () => {
      const { call, state } = await turn();
      const one = await call('compute_total', { items: [{ variant: set, quantity: 1 }], city_text: 'agadir' });
      expect(one).toMatchObject({ ok: true, subtotalDh: 199, discountDh: 0, deliveryFeeDh: 19, totalDh: 218, city: 'Agadir' });
      const two = await call('compute_total', { items: [{ variant: set, quantity: 1 }, { variant: ring, quantity: 1 }], city_text: 'agadir' });
      expect(two).toMatchObject({ subtotalDh: 298, freeShipping: true, deliveryFeeDh: 0, totalDh: 298, offer: '2 pièces = livraison gratuite' });
      expect([...state.amounts]).toEqual(expect.arrayContaining([199, 19, 218, 298, 99]));
      expect(state.amounts.has(217)).toBe(false);
      expect(state.calls.map((c) => c.name)).toEqual(['compute_total', 'compute_total']);
    });
    it('gives no total without a known city', async () => {
      const { call } = await turn();
      expect(await call('compute_total', { items: [{ variant: set, quantity: 1 }] })).toMatchObject({ subtotalDh: 199, deliveryFeeDh: null, totalDh: null });
      expect(await call('compute_total', { items: [{ variant: set, quantity: 1 }], city_text: 'Kenitra' })).toMatchObject({ totalDh: null, cityStatus: 'unknown' });
    });
    it('refuses an unknown reference', async () => {
      const { call } = await turn();
      expect(await call('compute_total', { items: [{ variant: 'v_12345678', quantity: 1 }] })).toMatchObject({ ok: false, error: 'unknown_ref' });
    });
  });

  describe('send_media', () => {
    it('queues the real photo of the variant, once', async () => {
      const { call, state } = await turn();
      expect(await call('send_media', { variant: ring, kind: 'photo' })).toMatchObject({ ok: true, queued: true });
      expect(await call('send_media', { variant: ring, kind: 'photo' })).toMatchObject({ alreadyQueued: true });
      expect(state.media).toHaveLength(1);
      expect(state.media[0]).toMatchObject({ kind: 'photo', productName: 'Bague Soleil', metal: 'gold', path: `${shopId()}/photos/soleil-or-54.jpg` });
    });
    it('says so when there is no photo or no video, and invents nothing', async () => {
      const { call, state } = await turn();
      expect(await call('send_media', { variant: noPhoto, kind: 'photo' })).toMatchObject({ ok: false, error: 'no_photo' });
      expect(await call('send_media', { variant: set, kind: 'video' })).toMatchObject({ ok: false, error: 'no_video' });
      expect(await call('send_media', { variant: ring, kind: 'video' })).toMatchObject({ ok: true });
      expect(state.media).toHaveLength(1);
      expect(state.media[0]?.kind).toBe('video');
    });
  });

  describe('upsert_order_draft', () => {
    it('creates the order of the conversation and completes it over several calls', async () => {
      const { call } = await turn();
      const first = await call('upsert_order_draft', { items: [{ variant: set, quantity: 1 }], recipient_name: 'Khadija Elalami' });
      expect(first).toMatchObject({ ok: true, order: { number: 1, subtotalDh: 199, totalDh: 199 }, missing: ['phone', 'city', 'address'], problems: [] });
      const second = await call('upsert_order_draft', { recipient_phone: '06 62 48 19 73', city_text: 'agadir', address: 'Hay Salam, bloc C, n° 14' });
      expect(second).toMatchObject({ ok: true, order: { number: 1, phone: '+212662481973', city: 'Agadir', deliveryFeeDh: 19, totalDh: 218 }, missing: [] });
      const conversation = await db().selectFrom('conversations').select('active_order_id').where('id', '=', conversationId).executeTakeFirstOrThrow();
      const orders = await db().selectFrom('orders').selectAll().where('shop_id', '=', shopId()).execute();
      expect(orders).toHaveLength(1);
      expect(conversation.active_order_id).toBe(orders[0]?.id);
      expect(orders[0]).toMatchObject({ status: 'new', city_name: 'Agadir', is_sandbox: false, customer_id: backend.shop.customerId });
      // The customer's record learns her city and number (validation 24/10/2026: the lists showed « Karim, . »).
      expect(await db().selectFrom('customers').select(['city', 'phone']).where('id', '=', backend.shop.customerId).executeTakeFirstOrThrow()).toMatchObject({ city: 'Agadir', phone: '+212662481973' });
      const events = await db().selectFrom('order_events').select('kind').where('order_id', '=', orders[0]!.id).execute();
      expect(events).toEqual([{ kind: 'created' }]);
      expect(await db().selectFrom('domain_events').select('type').where('shop_id', '=', shopId()).where('type', '=', 'OrderCreated').execute()).toHaveLength(1);
    });
    it('replaces the list of articles and recomputes the amounts from the catalog', async () => {
      const { call } = await turn();
      await call('upsert_order_draft', { items: [{ variant: set, quantity: 1 }], city_text: 'agadir' });
      const changed = await call('upsert_order_draft', { items: [{ variant: set, quantity: 1 }, { variant: ring, quantity: 1 }] });
      expect(changed.order.items).toHaveLength(2);
      expect(changed.order).toMatchObject({ subtotalDh: 298, deliveryFeeDh: 0, totalDh: 298 });
    });
    it('refuses an invalid phone number but keeps the rest', async () => {
      const { call } = await turn();
      const result = await call('upsert_order_draft', { recipient_name: 'Sara', recipient_phone: '12345' });
      expect(result.ok).toBe(true);
      expect(result.problems[0]).toMatch(/invalid_phone/);
      expect(result.order.phone).toBeNull();
      expect(result.order.recipient).toBe('Sara');
    });
    it('does not accept a city that is unknown or not served', async () => {
      const { call } = await turn();
      const result = await call('upsert_order_draft', { items: [{ variant: set, quantity: 1 }], city_text: 'Kenitra' });
      expect(result.problems[0]).toMatch(/city_unknown/);
      expect(result.order.city).toBeNull();
      expect(result.order.deliveryFeeDh).toBe(0);
    });
    it('refuses what is out of stock', async () => {
      const { call } = await turn();
      expect(await call('upsert_order_draft', { items: [{ variant: outOfStock, quantity: 1 }] })).toMatchObject({ ok: false, error: 'out_of_stock', available: 0 });
      expect(await call('upsert_order_draft', { items: [{ variant: set, quantity: 4 }] })).toMatchObject({ ok: false, error: 'out_of_stock', available: 3 });
      expect(await db().selectFrom('orders').select('id').where('shop_id', '=', shopId()).execute()).toHaveLength(0);
    });
    it('does not touch an order the seller already has', async () => {
      const { call } = await turn();
      await call('upsert_order_draft', { items: [{ variant: set, quantity: 1 }], city_text: 'agadir' });
      await db().updateTable('orders').set({ status: 'to_validate' }).where('shop_id', '=', shopId()).execute();
      expect(await call('upsert_order_draft', { recipient_name: 'Autre' })).toMatchObject({ ok: false, error: 'order_locked', status: 'to_validate' });
    });
    it('numbers a sandbox order apart, without touching the shop counter', async () => {
      await db().updateTable('conversations').set({ is_sandbox: true }).where('id', '=', conversationId).execute();
      const { call } = await turn();
      const result = await call('upsert_order_draft', { items: [{ variant: set, quantity: 1 }] });
      expect(result.order.number).toBe(10000000);
      const shop = await db().selectFrom('shops').select('last_order_number').where('id', '=', shopId()).executeTakeFirstOrThrow();
      expect(shop.last_order_number).toBe(0);
    });
  });

  describe('request_confirmation and confirm_order', () => {
    async function completeDraft(call: (name: string, input: object) => Promise<any>) {
      return call('upsert_order_draft', { items: [{ variant: set, quantity: 1 }], recipient_name: 'Khadija Elalami', recipient_phone: '0662481973', city_text: 'agadir', address: 'Hay Salam, bloc C, n° 14' });
    }

    it('refuses the summary while the order is incomplete', async () => {
      const { call, state } = await turn();
      await call('upsert_order_draft', { items: [{ variant: set, quantity: 1 }] });
      expect(await call('request_confirmation', { question: 'Wach nconfirmi lik ?' })).toMatchObject({ ok: false, error: 'incomplete', missing: ['name', 'phone', 'city', 'address'] });
      expect(state.recap).toBeNull();
    });

    it('writes the summary from the server data, with the same amounts as compute_total', async () => {
      const { call, state } = await turn();
      await completeDraft(call);
      const total = await call('compute_total', { items: [{ variant: set, quantity: 1 }], city_text: 'agadir' });
      expect(await call('request_confirmation', { question: 'Wach nconfirmi lik ?' })).toMatchObject({ ok: true, totalDh: 218 });
      expect(state.recap).toMatchObject({
        lines: [{ label: 'Parure Lune · Doré', amount: '199 DH' }, { label: 'Livraison Agadir · 24 h', amount: '19 DH' }],
        total: `${total.totalDh} DH`,
        address: 'Khadija Elalami · Hay Salam, bloc C, n° 14 · Agadir · +212662481973',
        question: 'Wach nconfirmi lik ?',
        note: 'Ouverture du colis autorisée',
      });
    });

    async function recapSent(call: (name: string, input: object) => Promise<any>, state: TurnState, at: Date) {
      await call('request_confirmation', { question: 'Wach nconfirmi lik ?' });
      await db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'recap', sender: 'ai', payload: JSON.stringify(state.recap), created_at: at }).execute();
    }

    it('refuses to confirm without a summary, while it is still to be sent, or before the customer answered', async () => {
      const first = await turn();
      await completeDraft(first.call);
      expect(await first.call('confirm_order', {})).toMatchObject({ ok: false, error: 'not_confirmed', reason: 'no_recap' });
      await first.call('request_confirmation', { question: 'Wach nconfirmi lik ?' });
      expect(await first.call('confirm_order', {})).toMatchObject({ ok: false, reason: 'recap_not_sent_yet' });

      const second = await turn();
      await recapSent(second.call, second.state, new Date(Date.now() - 60_000));
      expect(await (await turn()).call('confirm_order', {})).toMatchObject({ ok: false, reason: 'no_answer' });
      const order = await db().selectFrom('orders').select('status').where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
      expect(order.status).toBe('new');
    });

    it('sends the order to the seller after the customer answered the summary', async () => {
      const { call, state } = await turn();
      await completeDraft(call);
      await recapSent(call, state, new Date(Date.now() - 60_000));
      await say('customer', 'iyeh, confirmi');
      const fresh = await turn();
      expect(await fresh.call('confirm_order', {})).toMatchObject({ ok: true, orderNumber: 1, status: 'to_validate' });
      expect(fresh.state.submittedOrder).toEqual({ number: 1 });
      const order = await db().selectFrom('orders').select(['status', 'total_dh']).where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
      expect(order).toMatchObject({ status: 'to_validate', total_dh: '218.00' });
      const history = await db().selectFrom('order_events').select(['actor', 'kind', 'to_status']).orderBy('seq').execute();
      expect(history.at(-1)).toEqual({ actor: 'ai', kind: 'status_changed', to_status: 'to_validate' });
      const line = await db().selectFrom('messages').select('payload').where('conversation_id', '=', conversationId).where('system_event', '=', 'order_created').executeTakeFirstOrThrow();
      expect(line.payload).toMatchObject({ order_number: 1 });
      expect(await fresh.call('confirm_order', {})).toMatchObject({ ok: false, error: 'no_draft' });
    });

    it('refuses to confirm a summary that no longer matches the order', async () => {
      const { call, state } = await turn();
      await completeDraft(call);
      await recapSent(call, state, new Date(Date.now() - 60_000));
      await say('customer', 'wah');
      await call('upsert_order_draft', { items: [{ variant: set, quantity: 1 }, { variant: ring, quantity: 1 }] });
      expect(await (await turn()).call('confirm_order', {})).toMatchObject({ ok: false, reason: 'recap_outdated' });
    });
  });

  describe('escalate and handoff_to_human', () => {
    it('does not ask the seller about a city that is in the table: it gives the tariff back', async () => {
      const { call } = await turn();
      const result = await call('escalate', { reason: 'city', customer_words: 'Wach kayn livraison l Agadir ?', question_fr: 'Livrez-vous à Agadir ?', city: 'Agadir' });
      expect(result).toMatchObject({ ok: false, error: 'city_is_served', city: 'Agadir', feeDh: 19, deliveryHours: 24 });
      expect(await db().selectFrom('escalations').select('id').where('shop_id', '=', shopId()).execute()).toHaveLength(0);
    });

    it('asks the seller once, and the agent stops on the conversation', async () => {
      const { call, state } = await turn();
      const input = { reason: 'city', customer_words: 'Kenitra', question_fr: 'Livrez-vous à Kenitra ?', city: 'Kenitra' };
      const first = await call('escalate', input);
      const again = await call('escalate', input);
      expect(again.id).toBe(first.id);
      expect(state.escalation).toEqual({ id: first.id, reason: 'city' });
      const rows = await db().selectFrom('escalations').selectAll().where('shop_id', '=', shopId()).execute();
      expect(rows).toHaveLength(1);
      expect(rows[0]).toMatchObject({ reason: 'city', status: 'open', city_name: 'Kenitra', from_sandbox: false, conversation_id: conversationId });
      expect((await db().selectFrom('conversations').select('mode').where('id', '=', conversationId).executeTakeFirstOrThrow()).mode).toBe('waiting');
      const lines = await db().selectFrom('messages').select('payload').where('conversation_id', '=', conversationId).where('system_event', '=', 'escalated').execute();
      expect(lines).toHaveLength(1);
      expect(await db().selectFrom('domain_events').select('type').where('shop_id', '=', shopId()).where('type', '=', 'EscalationCreated').execute()).toHaveLength(1);
    });
    it('marks a question asked in the sandbox', async () => {
      await db().updateTable('conversations').set({ is_sandbox: true }).where('id', '=', conversationId).execute();
      const { call } = await turn();
      await call('escalate', { reason: 'unknown', customer_words: 'عندكم ضمان؟', question_fr: 'Quelle est la garantie ?', translation_fr: 'Avez-vous une garantie ?' });
      const row = await db().selectFrom('escalations').selectAll().where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
      expect(row).toMatchObject({ from_sandbox: true, question_translation_fr: 'Avez-vous une garantie ?' });
    });
    it('hands an exchange to a human, with the order, and promises nothing', async () => {
      const { call, state } = await turn();
      await call('upsert_order_draft', { items: [{ variant: set, quantity: 1 }] });
      const result = await call('handoff_to_human', { kind: 'exchange', summary: 'Veut échanger sa bague', ai_said: 'La vendeuse va vous répondre' });
      expect(state.handoff).toEqual({ id: result.id, kind: 'exchange' });
      const request = await db().selectFrom('human_requests').selectAll().where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
      expect(request).toMatchObject({ kind: 'exchange', status: 'open', ai_said: 'La vendeuse va vous répondre' });
      expect(request.order_id).not.toBeNull();
      expect((await db().selectFrom('conversations').select('mode').where('id', '=', conversationId).executeTakeFirstOrThrow()).mode).toBe('to_handle');
      expect((await call('handoff_to_human', { kind: 'exchange', summary: 'encore' })).id).toBe(result.id);
    });
    it('leaves a conversation the seller took over to the seller', async () => {
      await db().updateTable('conversations').set({ mode: 'seller' }).where('id', '=', conversationId).execute();
      const { call } = await turn();
      await call('handoff_to_human', { kind: 'complaint', summary: 'Colère' });
      expect((await db().selectFrom('conversations').select('mode').where('id', '=', conversationId).executeTakeFirstOrThrow()).mode).toBe('seller');
    });
  });
});
