import type { ToolSet } from 'ai';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { AiProvider } from '../src/modules/ai/ai-provider.js';
import { productRef, variantRef } from '../src/modules/catalog/refs.js';
import { SalesAgentService } from '../src/modules/sales-agent/sales-agent.service.js';
import { SalesContextService } from '../src/modules/sales-agent/context/sales-context.service.js';
import { SalesToolsFactory } from '../src/modules/sales-agent/tools/sales-tools.factory.js';
import { TurnState } from '../src/modules/sales-agent/tools/turn-state.js';
import { startBackend } from './support/app.js';
import { FakeAiProvider } from './support/fake-ai.js';
import { addProduct } from './support/fixtures.js';

const NOON = new Date('2026-10-23T12:00:00Z');
const TODAY = '2026-10-23';

/**
 * What the validation on the real phones asked of the agent: write in the script she writes in, know where her order is,
 * negotiate like a merchant (the server decides), never guess a city, never promise a check without asking, never repeat itself.
 */
describe('the agent as a merchant (fake model, local database)', () => {
  const fake = new FakeAiProvider();
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let agent: SalesAgentService;
  let conversationId: string;
  let gold54: string;
  let gold56: string;
  const db = () => backend.database.db;
  const shopId = () => backend.shop.shopId;
  let clock = Date.parse('2026-10-23T11:00:00Z');

  beforeAll(async () => {
    backend = await startBackend({ overrides: [{ provide: AiProvider, useValue: fake }] });
    agent = backend.get(SalesAgentService);
    const product = await addProduct(db(), shopId(), { name: 'Bague Soleil', price_dh: '99' });
    const a = await db().insertInto('variants').values({ shop_id: shopId(), product_id: product.id, option1: 'Doré', option2: '54', stock: 5 }).returning('id').executeTakeFirstOrThrow();
    const b = await db().insertInto('variants').values({ shop_id: shopId(), product_id: product.id, option1: 'Doré', option2: '56', stock: 3 }).returning('id').executeTakeFirstOrThrow();
    gold54 = variantRef(a.id);
    gold56 = variantRef(b.id);
    await db().insertInto('cities').values({ shop_id: shopId(), name: 'Agadir', alt_names: ['agadir'], fee_dh: '19', delivery_hours: 24, sort_order: 1 }).execute();
  });
  afterAll(async () => {
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('escalations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('orders').where('shop_id', '=', shopId()).execute();
    await db().updateTable('shop_settings').set({ negotiation_max_percent: 10, free_delivery_from_dh: null }).where('shop_id', '=', shopId()).execute();
    await backend.stop();
  });
  beforeEach(async () => {
    fake.replies = [];
    fake.calls = [];
    await db().deleteFrom('escalations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('orders').where('shop_id', '=', shopId()).execute();
    await db().updateTable('customers').set({ city: null }).where('id', '=', backend.shop.customerId).execute();
    await db().updateTable('shop_settings').set({ ai_paused: false, monthly_budget_dh: '1500', negotiation_max_percent: 10, free_delivery_from_dh: null }).where('shop_id', '=', shopId()).execute();
    conversationId = (await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow()).id;
  });

  const say = (sender: 'customer' | 'ai' | 'seller', body: string) =>
    db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'text', sender, body, created_at: new Date((clock += 1000)) }).execute();
  const voice = (transcript: string) =>
    db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'voice', sender: 'customer', transcript, created_at: new Date((clock += 1000)) }).execute();
  async function turn() {
    const context = await backend.get(SalesContextService).build(db(), shopId(), conversationId, { now: NOON });
    const state = new TurnState(shopId(), conversationId, context, TODAY);
    const tools: ToolSet = backend.get(SalesToolsFactory).forTurn(state);
    const call = async (name: string, input: object): Promise<any> => (tools[name] as any).execute(input, { toolCallId: 't', messages: [] });
    return { state, call, context };
  }
  const order = (number: number, status: string, customerId = backend.shop.customerId) =>
    db()
      .insertInto('orders')
      .values({ shop_id: shopId(), number, customer_id: customerId, subtotal_dh: '297', delivery_fee_dh: '19', total_dh: '316', status: status as never, city_name: 'Agadir' })
      .returning('id')
      .executeTakeFirstOrThrow();

  describe('the script she writes in', () => {
    it('does not follow a voice note transcribed in Arabic letters when she writes in Latin letters', async () => {
      await say('customer', 'Salam khouya bghit n3ref les offres li 3ndkom');
      await say('ai', 'Salam ! Kifach n3awnak ?');
      await voice('أين وصلت الكوموند ديالي؟');
      await say('customer', 'Makntich 3titini le numero dyal la commande dyali');
      const { context } = await turn();
      expect(context.languageTexts).toEqual(['Salam khouya bghit n3ref les offres li 3ndkom', 'Makntich 3titini le numero dyal la commande dyali']);
      expect(context.customerTexts).toContain('أين وصلت الكوموند ديالي؟');
      const variable = context.messages[0]?.content as string;
      expect(variable).toContain('lettres ARABES');
    });

    it('answers darija written in Latin letters in Arabic letters, and refuses Latin letters, even after a voice note', async () => {
      await say('customer', 'Salam bghit chkara bague');
      await say('ai', 'Salam ! Chno bghiti ?');
      await voice('وين وصلت الكوموند');
      await say('customer', 'Fin wslat la commande dyali ?');
      fake.replies.push({ text: 'Ghadi n3awnek, goul lia numero dyal tlab.', usage: { input: 3000, cached: 0, output: 12 } }, { text: 'غادي نعاونك، قول ليا رقم الطلب ديالك.', usage: { input: 3000, cached: 0, output: 12 } });
      const outcome = await agent.runTurn(shopId(), conversationId, NOON);
      expect(outcome.status).toBe('replied');
      if (outcome.status !== 'replied') return;
      expect(outcome.draft.check.result).toBe('retried');
      expect(outcome.draft.text).toBe('غادي نعاونك، قول ليا رقم الطلب ديالك.');
    });
  });

  describe('where is my order', () => {
    it('puts her orders, and only hers, in what the agent reads', async () => {
      await order(1001, 'shipped');
      const other = await db().insertInto('customers').values({ shop_id: shopId(), name: 'Une autre', wa_id: '212600000999', phone: '+212600000999' }).returning('id').executeTakeFirstOrThrow();
      await order(1002, 'confirmed', other.id);
      await say('customer', 'Fin wslat la commande dyali ?');
      const { context } = await turn();
      const variable = context.messages[0]?.content as string;
      expect(variable).toContain('Commande #1001');
      expect(variable).toContain('expédiée');
      expect(variable).not.toContain('#1002');
      expect(context.orders.map((o) => o.number)).toEqual([1001]);
      await db().deleteFrom('orders').where('customer_id', '=', other.id).execute();
      await db().deleteFrom('customers').where('id', '=', other.id).execute();
    });

    it('get_order_status answers for her order and never finds another customer’s', async () => {
      await order(1001, 'to_validate');
      const other = await db().insertInto('customers').values({ shop_id: shopId(), name: 'Une autre', wa_id: '212600000998', phone: '+212600000998' }).returning('id').executeTakeFirstOrThrow();
      await order(1002, 'shipped', other.id);
      await say('customer', 'Wach la commande 1002 wslat ?');
      const { call } = await turn();
      expect(await call('get_order_status', { order_number: 1001 })).toMatchObject({ ok: true, orders: [{ number: 1001, status: 'to_validate', totalDh: 316 }] });
      const foreign = await call('get_order_status', { order_number: 1002 });
      expect(foreign).toMatchObject({ ok: true, requestedNumberNotFound: 1002, orders: [{ number: 1001 }] });
      expect(JSON.stringify(foreign)).not.toContain('"number":1002');
      expect(await call('get_order_status', {})).toMatchObject({ ok: true });
      await db().deleteFrom('orders').where('customer_id', '=', other.id).execute();
      await db().deleteFrom('customers').where('id', '=', other.id).execute();
    });

    it('lets the reply quote the total of an order she already placed', async () => {
      await order(1001, 'confirmed');
      await say('customer', 'Chhal khlst f la commande dyali ?');
      fake.replies.push({ text: 'هادي الكوموند #1001 زوينة، المجموع ديالها 316 درهم.', usage: { input: 3000, cached: 0, output: 12 } });
      const outcome = await agent.runTurn(shopId(), conversationId, NOON);
      expect(outcome.status === 'replied' && outcome.draft.check.result).toBe('passed');
    });
  });

  describe('negotiate: the server decides, step by step', () => {
    const items = () => [{ variant: gold54, quantity: 3 }];

    it('resists first, then concedes by steps up to the limit, then asks the seller', async () => {
      await say('customer', 'Bghit 3 bagues l agadir, dir lia ghir 250 dh');
      const { call } = await turn();
      const base = { items: items(), city_text: 'agadir', asked_total_dh: 250 };
      expect(await call('negotiate', base)).toMatchObject({ ok: true, decision: 'resist', standardTotalDh: 316 });
      expect(await call('negotiate', base)).toMatchObject({ decision: 'concede', atLimit: false, offeredTotalDh: 304, offeredDiscountDh: 12 });
      expect(await call('negotiate', base)).toMatchObject({ decision: 'concede', offeredTotalDh: 295 });
      expect(await call('negotiate', base)).toMatchObject({ decision: 'concede', atLimit: true, offeredTotalDh: 286 });
      expect(await call('negotiate', base)).toMatchObject({ decision: 'ask_seller', offeredTotalDh: 286 });
      const questions = await db().selectFrom('escalations').select(['reason', 'question_fr']).where('shop_id', '=', shopId()).execute();
      expect(questions).toHaveLength(1);
      expect(questions[0]?.question_fr).toContain('250 DH');
      expect(questions[0]?.question_fr).toContain('316 DH');
      // Asking again does not pile up questions.
      await call('negotiate', base);
      expect(await db().selectFrom('escalations').select('id').where('shop_id', '=', shopId()).execute()).toHaveLength(1);
    });

    it('gives only what she asks for when it is less than the step', async () => {
      await say('customer', 'Bghit 3 bagues l agadir, dir lia 310 dh');
      const { call } = await turn();
      const base = { items: items(), city_text: 'agadir', asked_total_dh: 310 };
      await call('negotiate', base);
      expect(await call('negotiate', base)).toMatchObject({ decision: 'concede', offeredTotalDh: 310 });
    });

    it('makes every later price follow what was conceded: compute_total and the order', async () => {
      await say('customer', 'Bghit 3 bagues l agadir, nqes lia chwiya');
      const { call } = await turn();
      const base = { items: items(), city_text: 'agadir' };
      await call('negotiate', base);
      await call('negotiate', base);
      expect(await call('compute_total', base)).toMatchObject({ totalDh: 304, negotiatedDiscountDh: 12 });
      const draft = await call('upsert_order_draft', { items: items(), recipient_name: 'Salima', recipient_phone: '0662481973', city_text: 'agadir', address: 'Hay Salam n 14' });
      expect(draft.order).toMatchObject({ discountDh: 12, totalDh: 304 });
    });

    it('never goes below zero room: a firm price (limit 0) is held, then goes to the seller', async () => {
      await db().updateTable('shop_settings').set({ negotiation_max_percent: 0 }).where('shop_id', '=', shopId()).execute();
      await say('customer', 'Bghit 3 bagues l agadir, nqes lia chwiya');
      const { call } = await turn();
      const base = { items: items(), city_text: 'agadir' };
      expect(await call('negotiate', base)).toMatchObject({ decision: 'firm' });
      expect(await call('negotiate', base)).toMatchObject({ decision: 'firm' });
      expect(await call('negotiate', base)).toMatchObject({ decision: 'ask_seller' });
    });

    it('prices a jewel reference like one of its variants, and keeps the order line strict', async () => {
      await say('customer', 'Bghit 3 bagues l agadir, nqes lia chwiya');
      const { call, context } = await turn();
      const jewel = productRef(context.catalog.products[0]!.id);
      expect(await call('compute_total', { items: [{ variant: jewel, quantity: 3 }], city_text: 'agadir' })).toMatchObject({ ok: true, totalDh: 316 });
      expect(await call('negotiate', { items: [{ variant: jewel, quantity: 3 }], city_text: 'agadir' })).toMatchObject({ ok: true, decision: 'resist', standardTotalDh: 316 });
      expect(await call('upsert_order_draft', { items: [{ variant: jewel, quantity: 3 }] })).toMatchObject({ ok: false, error: 'unknown_ref', next: expect.stringContaining('VARIANTE') });
    });

    it('applies the price the seller wrote, and only that price', async () => {
      await say('customer', 'Bghit 3 bagues l agadir, dir lia ghir 250 dh');
      await say('seller', 'ok 270 DH tout compris');
      const { call } = await turn();
      const base = { items: items(), city_text: 'agadir' };
      expect(await call('negotiate', { ...base, seller_agreed_total_dh: 200 })).toMatchObject({ ok: false, error: 'seller_price_not_found' });
      expect(await call('negotiate', { ...base, seller_agreed_total_dh: 270 })).toMatchObject({ ok: true, decision: 'seller_agreed', offeredTotalDh: 270 });
      expect(await call('compute_total', base)).toMatchObject({ totalDh: 270 });
    });

    it('offers free delivery from the basket the seller set, and tells her what is missing', async () => {
      await db().updateTable('shop_settings').set({ free_delivery_from_dh: '350' }).where('shop_id', '=', shopId()).execute();
      await say('customer', 'Bghit 3 bagues l agadir, livraison fabor');
      const { call } = await turn();
      expect(await call('negotiate', { items: items(), city_text: 'agadir', wants_free_delivery: true })).toMatchObject({ decision: 'upsell', freeDeliveryFromDh: 350, freeDeliveryMissingDh: 53 });
      expect(await call('compute_total', { items: [{ variant: gold54, quantity: 4 }], city_text: 'agadir' })).toMatchObject({ deliveryFeeDh: 0, freeShipping: true, totalDh: 396 });
    });
  });

  describe('a city she did not give is never used', () => {
    it('asks for the city instead of quoting one', async () => {
      await say('customer', 'Bghit 3 bagues, chhal ?');
      const { call } = await turn();
      expect(await call('get_delivery_fee', { city_text: 'Agadir' })).toMatchObject({ ok: false, error: 'city_not_given' });
      expect(await call('compute_total', { items: [{ variant: gold54, quantity: 1 }], city_text: 'Agadir' })).toMatchObject({ ok: false, error: 'city_not_given' });
      const draft = await call('upsert_order_draft', { items: [{ variant: gold54, quantity: 1 }], city_text: 'Agadir' });
      expect(draft.problems.join(' ')).toContain('city_not_given');
      expect(draft.missing).toContain('city');
    });

    it('accepts it once she wrote it, in any spelling the table knows', async () => {
      await say('customer', 'Bghit 3 bagues l Gadir');
      await db().updateTable('cities').set({ alt_names: ['agadir', 'gadir'] }).where('shop_id', '=', shopId()).execute();
      const { call } = await turn();
      expect(await call('get_delivery_fee', { city_text: 'Agadir' })).toMatchObject({ status: 'found', city: 'Agadir', feeDh: 19 });
    });
  });

  describe('stock by quantity', () => {
    it('says what is enough, and the exact stock of the other sizes', async () => {
      const { call } = await turn();
      expect(await call('check_stock', { variant: gold54, quantity: 9 })).toMatchObject({
        stock: 5,
        requested: 9,
        enough: false,
        productStockTotal: 8,
        otherVariants: [{ variant: 'Doré · 56', stock: 3 }],
      });
      expect(await call('check_stock', { variant: gold56, quantity: 3 })).toMatchObject({ enough: true });
    });
  });

  describe('promises and repetition', () => {
    it.each([
      ['واش كاين التوصيل نهار الأحد؟', 'كنشيك وكنرجع ليك'],
      ['واش كاين التوصيل نهار الأحد؟', 'غادي نتحقق ونرد عليك'],
      ['livraison nhar l ahad ?', 'kanchik w nrje3 lik'],
      ['livraison nhar l ahad ?', 'Ghadi nt2ekked w nrje3 lik'],
    ])('asks the seller itself when she is promised a check: %s → %s', async (question, promise) => {
      await say('customer', question);
      fake.replies.push({ text: promise, usage: { input: 3000, cached: 0, output: 12 } });
      const outcome = await agent.runTurn(shopId(), conversationId, NOON);
      expect(outcome.status === 'replied' && outcome.draft.state.escalation).toMatchObject({ reason: 'unknown' });
      expect(await db().selectFrom('escalations').select('id').where('shop_id', '=', shopId()).execute()).toHaveLength(1);
    });

    it('does not ask the seller when the tools answered', async () => {
      await say('customer', 'Bghit 3 bagues l agadir');
      fake.replies.push({ toolCalls: [{ name: 'get_delivery_fee', input: { city_text: 'agadir' } }], usage: { input: 3000, cached: 0, output: 12 } });
      fake.replies.push({ text: 'التوصيل لأكادير ب 19 درهم، غادي نشوف الستوك ديالها.', usage: { input: 3000, cached: 0, output: 12 } });
      const outcome = await agent.runTurn(shopId(), conversationId, NOON);
      expect(outcome.status === 'replied' && outcome.draft.state.escalation).toBeNull();
    });

    it('refuses to say the same thing twice in a row', async () => {
      await say('customer', 'Bghit lowlani fihom');
      await say('ai', 'سمح ليا، ما عنديش الصور ديال الجواهر دابا.');
      await say('customer', 'Ah rah glt lik lowlani f la list');
      fake.replies.push(
        { text: 'سمح ليا، ما عنديش الصور ديال الجواهر دابا.', usage: { input: 3000, cached: 0, output: 12 } },
        { text: 'واخا، الخاتم سوليل هادا، بغيتي المقاس 54 ولا 56 ؟', usage: { input: 3000, cached: 0, output: 12 } },
      );
      const outcome = await agent.runTurn(shopId(), conversationId, NOON);
      expect(outcome.status === 'replied' && outcome.draft.check.result).toBe('retried');
      expect(outcome.status === 'replied' && outcome.draft.text).toContain('سوليل');
    });
  });
});
