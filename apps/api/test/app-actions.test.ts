import { Test } from '@nestjs/testing';
import { FastifyAdapter, type NestFastifyApplication } from '@nestjs/platform-fastify';
import { createClient } from '@supabase/supabase-js';
import { sql } from 'kysely';
import { randomUUID } from 'node:crypto';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { AppModule } from '../src/app.module.js';
import { DatabaseService } from '../src/database/database.service.js';
import { RelayAnswerHandler } from '../src/modules/escalations/relay-answer.handler.js';
import { AiProvider } from '../src/modules/ai/ai-provider.js';
import { useTestEnv } from './support/env.js';
import { createShop, addProduct } from './support/fixtures.js';
import { FakeAiProvider } from './support/fake-ai.js';
import { localSupabase } from './support/supabase.js';

// What the seller does from the app beyond reading and configuring: mark read, answer a question, close a request,
// validate and take back, choose a status or a courier, enter an order by hand.
describe('the actions of the app (fake model, local database and Auth)', () => {
  const fake = new FakeAiProvider();
  let app: NestFastifyApplication;
  let db: DatabaseService['db'];
  let shop: Awaited<ReturnType<typeof createShop>>;
  let productId: string;
  let variantId: string;
  const supabase = localSupabase();
  const admin = createClient(supabase.url, supabase.secretKey, { auth: { persistSession: false } });
  const password = `Pw-${randomUUID()}`;
  const userIds: string[] = [];
  const tokens = { owner: '', agent: '', outsider: '' };

  async function newUser(role: keyof typeof tokens, member?: 'owner' | 'agent'): Promise<void> {
    const email = `${role}-${randomUUID().slice(0, 8)}@test.local`;
    const id = (await admin.auth.admin.createUser({ email, password, email_confirm: true })).data.user!.id;
    userIds.push(id);
    if (member) await db.insertInto('shop_members').values({ shop_id: shop.shopId, user_id: id, role: member }).execute();
    tokens[role] = (await createClient(supabase.url, supabase.publishableKey, { auth: { persistSession: false } }).auth.signInWithPassword({ email, password })).data.session!.access_token;
  }

  beforeAll(async () => {
    useTestEnv();
    process.env.USD_TO_DH = '10';
    process.env.SUPABASE_URL = supabase.url;
    process.env.SUPABASE_SECRET_KEY = supabase.secretKey;
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).overrideProvider(AiProvider).useValue(fake).compile();
    app = moduleRef.createNestApplication<NestFastifyApplication>(new FastifyAdapter(), { rawBody: true });
    await app.init();
    await app.getHttpAdapter().getInstance().ready();
    db = app.get(DatabaseService).db;
    shop = await createShop(db);
    await newUser('owner', 'owner');
    await newUser('agent', 'agent');
    await newUser('outsider');
    productId = (await addProduct(db, shop.shopId, { name: 'Bague Soleil', price_dh: '99' })).id;
    variantId = (await db.insertInto('variants').values({ shop_id: shop.shopId, product_id: productId, option1: 'Doré', option2: '54', stock: 5 }).returning('id').executeTakeFirstOrThrow()).id;
    await db.insertInto('cities').values({ shop_id: shop.shopId, name: 'Agadir', alt_names: ['agadir'], fee_dh: '19', delivery_hours: 24, sort_order: 1 }).execute();
    await db.updateTable('couriers').set({ served_cities: ['Casablanca'], sort_order: 1 }).where('id', '=', shop.courierId).execute();
  }, 60_000);

  afterAll(async () => {
    await shop.cleanup();
    for (const id of userIds) await admin.auth.admin.deleteUser(id);
    await app.close();
  });

  const call = (url: string, token: string | null, payload?: unknown) =>
    app.inject({ method: 'POST', url, headers: { ...(token ? { authorization: `Bearer ${token}` } : {}), 'content-type': 'application/json' }, payload: JSON.stringify(payload ?? {}) });

  async function conversation(values: Partial<{ mode: 'ai' | 'waiting' | 'to_handle' | 'seller'; unread_count: number; language: 'darija_latin' | 'darija_arabic' | 'french' }> = {}) {
    const customer = await db.insertInto('customers').values({ shop_id: shop.shopId, name: 'Rania Test', wa_id: `2126${Math.floor(10000000 + Math.random() * 89999999)}` }).returning('id').executeTakeFirstOrThrow();
    const row = await db.insertInto('conversations').values({ shop_id: shop.shopId, customer_id: customer.id, ...values }).returning('id').executeTakeFirstOrThrow();
    return { id: row.id, customerId: customer.id };
  }
  const question = (conversationId: string, extra: Record<string, unknown> = {}) =>
    db
      .insertInto('escalations')
      .values({ shop_id: shop.shopId, conversation_id: conversationId, reason: 'unknown', question: 'Vous livrez le dimanche ?', question_fr: 'Livrez-vous le dimanche ?', summary: 'test', ...extra } as never)
      .returning('id')
      .executeTakeFirstOrThrow();
  async function toValidateOrder(quantity = 2) {
    const id = await shop.order('to_validate');
    await db.insertInto('order_items').values({ shop_id: shop.shopId, order_id: id, variant_id: variantId, product_id: productId, product_name: 'Bague Soleil', variant_label: 'Doré · 54', quantity, unit_price_dh: '99' }).execute();
    return id;
  }
  const stock = async () => (await db.selectFrom('variants').select('stock').where('id', '=', variantId).executeTakeFirstOrThrow()).stock;

  describe('mark read', () => {
    it('resets the unread counter, for any member', async () => {
      const c = await conversation({ unread_count: 3 });
      expect((await call(`/conversations/${c.id}/read`, tokens.agent)).statusCode).toBe(200);
      expect((await db.selectFrom('conversations').select('unread_count').where('id', '=', c.id).executeTakeFirstOrThrow()).unread_count).toBe(0);
      expect((await call(`/conversations/${c.id}/read`, tokens.agent)).statusCode).toBe(200);
    });
    it('refuses an outsider and an unknown conversation', async () => {
      const c = await conversation();
      expect((await call(`/conversations/${c.id}/read`, tokens.outsider)).statusCode).toBe(403);
      expect((await call(`/conversations/${randomUUID()}/read`, tokens.owner)).statusCode).toBe(404);
    });
  });

  describe('answer a question', () => {
    it('answers at once, then rewords the answer for the customer in the background, remembers it for all, and gives the conversation back to the AI', async () => {
      fake.calls = [];
      const c = await conversation({ mode: 'waiting', language: 'darija_latin' });
      const q = await question(c.id);
      const response = await call(`/escalations/${q.id}/answer`, tokens.agent, { text: 'Oui, nous livrons le dimanche.', scope: 'general' });
      expect(response.statusCode).toBe(200);
      const outcome = response.json() as { messageId: string; learnedId: string };
      // The seller got her answer without waiting for the model: the message holds her words, waiting to be reworded and sent.
      const pending = await db.selectFrom('messages').selectAll().where('id', '=', outcome.messageId).executeTakeFirstOrThrow();
      expect(pending).toMatchObject({ sender: 'ai', body: 'Oui, nous livrons le dimanche.', relayed: true, original_body: 'Oui, nous livrons le dimanche.' });
      expect(pending.payload).toMatchObject({ relay_pending: true });
      expect(fake.calls).toHaveLength(0);
      expect(await db.selectFrom('escalations').select(['status', 'answer_text', 'answer_scope']).where('id', '=', q.id).executeTakeFirstOrThrow()).toEqual({ status: 'answered', answer_text: 'Oui, nous livrons le dimanche.', answer_scope: 'general' });
      expect(await db.selectFrom('knowledge_entries').select(['question', 'answer', 'active']).where('id', '=', outcome.learnedId).executeTakeFirstOrThrow()).toEqual({ question: 'Livrez-vous le dimanche ?', answer: 'Oui, nous livrons le dimanche.', active: true });
      expect((await db.selectFrom('conversations').select('mode').where('id', '=', c.id).executeTakeFirstOrThrow()).mode).toBe('ai');
      expect(await db.selectFrom('activity_events').select(['kind', 'remembered']).where('escalation_id', '=', q.id).executeTakeFirstOrThrow()).toEqual({ kind: 'seller_answered', remembered: true });

      // The background job: reworded in her language, then sent, once.
      fake.replies.push({ text: 'ايه، كنوصلو نهار الأحد.', usage: { input: 80, output: 10 } });
      await app.get(RelayAnswerHandler).handle({ messageId: outcome.messageId });
      const sent = await db.selectFrom('messages').select(['body', 'payload']).where('id', '=', outcome.messageId).executeTakeFirstOrThrow();
      expect(sent.body).toBe('ايه، كنوصلو نهار الأحد.');
      expect(sent.payload).not.toHaveProperty('relay_pending');
      expect(await db.selectFrom('ai_runs').select('purpose').where('conversation_id', '=', c.id).executeTakeFirstOrThrow()).toEqual({ purpose: 'translation' });
      await app.get(RelayAnswerHandler).handle({ messageId: outcome.messageId });
      expect(fake.calls).toHaveLength(1);
    });

    it('asks again, once, when the rewording is in the wrong script (Latin letters to a customer who writes in Arabic letters)', async () => {
      fake.calls = [];
      const c = await conversation({ mode: 'waiting', language: 'darija_arabic' });
      const q = await question(c.id);
      const { messageId } = (await call(`/escalations/${q.id}/answer`, tokens.owner, { text: 'hadi 9ilada chabiha b deheb', scope: 'particular' })).json() as { messageId: string };
      fake.replies.push({ text: 'hadi 9ilada chabiha b deheb', usage: { input: 80, output: 10 } }, { text: 'هاد القلادة شبيهة بالذهب', usage: { input: 80, output: 10 } });
      await app.get(RelayAnswerHandler).handle({ messageId });
      expect((await db.selectFrom('messages').select('body').where('id', '=', messageId).executeTakeFirstOrThrow()).body).toBe('هاد القلادة شبيهة بالذهب');
      expect(fake.calls).toHaveLength(2);
    });

    it('gives darija in Arabic letters to a customer who wrote in French, and says in the prompt to speak in the polite plural', async () => {
      fake.calls = [];
      const c = await conversation({ mode: 'waiting', language: 'french' });
      const q = await question(c.id);
      const { messageId } = (await call(`/escalations/${q.id}/answer`, tokens.owner, { text: 'Oui, nous livrons le dimanche.', scope: 'particular' })).json() as { messageId: string };
      fake.replies.push({ text: 'إيه، كنوصلو نهار الأحد.', usage: { input: 80, output: 10 } });
      await app.get(RelayAnswerHandler).handle({ messageId });
      expect((await db.selectFrom('messages').select('body').where('id', '=', messageId).executeTakeFirstOrThrow()).body).toBe('إيه، كنوصلو نهار الأحد.');
      expect(fake.calls).toHaveLength(1);
      const prompt = JSON.stringify(fake.calls[0]);
      expect(prompt).toContain('lettres ARABES');
      expect(prompt).toContain('pluriel poli');
      expect(prompt).not.toContain('en français. Réécris');
    });

    it('asks again, once, when the rewording uses نتي or لالة', async () => {
      fake.calls = [];
      const c = await conversation({ mode: 'waiting', language: 'darija_arabic' });
      const q = await question(c.id);
      const { messageId } = (await call(`/escalations/${q.id}/answer`, tokens.owner, { text: 'Oui, nous livrons le dimanche.', scope: 'particular' })).json() as { messageId: string };
      fake.replies.push({ text: 'لالة، نتي غادي توصلك السلعة نهار الأحد.', usage: { input: 80, output: 10 } }, { text: 'غادي توصلكم السلعة نهار الأحد.', usage: { input: 80, output: 10 } });
      await app.get(RelayAnswerHandler).handle({ messageId });
      expect((await db.selectFrom('messages').select('body').where('id', '=', messageId).executeTakeFirstOrThrow()).body).toBe('غادي توصلكم السلعة نهار الأحد.');
      expect(fake.calls).toHaveLength(2);
      expect(JSON.stringify(fake.calls[1])).toContain('forme d\'adresse');
    });

    it('uses the AI\'s own wording when the seller picks one of its suggestions (no model call)', async () => {
      const c = await conversation({ mode: 'waiting', language: 'darija_latin' });
      const q = await question(c.id, { suggestions: JSON.stringify([{ text: 'Oui, c\'est possible.', adapted: 'Iyeh, momkin.' }]) });
      const response = await call(`/escalations/${q.id}/answer`, tokens.owner, { text: 'Oui, c\'est possible.', scope: 'particular' });
      expect(response.statusCode).toBe(200);
      const { messageId, learnedId } = response.json() as { messageId: string; learnedId: string | null };
      expect((await db.selectFrom('messages').select('body').where('id', '=', messageId).executeTakeFirstOrThrow()).body).toBe('Iyeh, momkin.');
      expect(learnedId).toBeNull();
    });

    it('sends the seller\'s own words when the model is unavailable', async () => {
      const c = await conversation({ mode: 'waiting', language: 'darija_latin' });
      const q = await question(c.id);
      // The fake model has no reply left: the call fails.
      const { messageId } = (await call(`/escalations/${q.id}/answer`, tokens.owner, { text: 'Oui.', scope: 'particular' })).json() as { messageId: string };
      await app.get(RelayAnswerHandler).handle({ messageId });
      expect((await db.selectFrom('messages').select('body').where('id', '=', messageId).executeTakeFirstOrThrow()).body).toBe('Oui.');
    });

    it('does not answer twice (409), refuses outsiders (403) and a city without its fee (422)', async () => {
      const c = await conversation({ mode: 'waiting', language: 'french' });
      const q = await question(c.id);
      expect((await call(`/escalations/${q.id}/answer`, tokens.outsider, { text: 'Oui.', scope: 'particular' })).statusCode).toBe(403);
      expect((await call(`/escalations/${q.id}/answer`, tokens.owner, { text: 'Oui.', scope: 'particular' })).statusCode).toBe(200);
      expect((await call(`/escalations/${q.id}/answer`, tokens.owner, { text: 'Non.', scope: 'particular' })).statusCode).toBe(409);
      expect((await call(`/escalations/${randomUUID()}/answer`, tokens.owner, { text: 'Non.', scope: 'particular' })).statusCode).toBe(404);
      const city = await question(c.id, { reason: 'city', city_name: 'Essaouira', question: 'Vous livrez à Essaouira ?' });
      expect((await call(`/escalations/${city.id}/answer`, tokens.owner, { text: 'Oui, 40 DH.', scope: 'general' })).statusCode).toBe(422);
      expect((await call(`/escalations/${city.id}/answer`, tokens.owner, { text: 'x', scope: 'general', city: { name: 'Essaouira', feeDh: -1, deliveryHours: 48 } })).statusCode).toBe(400);
    });

    it('adds the unknown city to the delivery table', async () => {
      const c = await conversation({ mode: 'waiting', language: 'french' });
      const q = await question(c.id, { reason: 'city', city_name: 'Essaouira', question: 'Vous livrez à Essaouira ?' });
      const response = await call(`/escalations/${q.id}/answer`, tokens.owner, { text: 'Oui, 40 DH, 72 h.', scope: 'general', city: { name: 'Essaouira', altNames: ['swira'], feeDh: 40, deliveryHours: 72 } });
      expect(response.statusCode).toBe(200);
      expect((response.json() as { addedCity: string }).addedCity).toBe('Essaouira');
      expect(await db.selectFrom('cities').select(['fee_dh', 'delivery_hours', 'served']).where('shop_id', '=', shop.shopId).where('name', '=', 'Essaouira').executeTakeFirstOrThrow()).toEqual({ fee_dh: '40.00', delivery_hours: 72, served: true });
    });

    it('answers a question of the sandbox without sending anything', async () => {
      const q = await db.insertInto('escalations').values({ shop_id: shop.shopId, from_sandbox: true, reason: 'unknown', question: 'Test ?', question_fr: 'Test ?' }).returning('id').executeTakeFirstOrThrow();
      const response = await call(`/escalations/${q.id}/answer`, tokens.owner, { text: 'Réponse.', scope: 'particular' });
      expect(response.statusCode).toBe(200);
      expect((response.json() as { messageId: string | null }).messageId).toBeNull();
    });
  });

  describe('human requests', () => {
    it('closes the request and gives the conversation back to the AI, once', async () => {
      const c = await conversation({ mode: 'to_handle' });
      const r = await db.insertInto('human_requests').values({ shop_id: shop.shopId, conversation_id: c.id, kind: 'exchange', summary: 'échange', ai_said: 'ok' }).returning('id').executeTakeFirstOrThrow();
      expect((await call(`/human-requests/${r.id}/handled`, tokens.outsider)).statusCode).toBe(403);
      expect((await call(`/human-requests/${r.id}/handled`, tokens.agent)).statusCode).toBe(200);
      expect((await call(`/human-requests/${r.id}/handled`, tokens.agent)).statusCode).toBe(200);
      expect((await db.selectFrom('human_requests').select('status').where('id', '=', r.id).executeTakeFirstOrThrow()).status).toBe('handled');
      expect((await db.selectFrom('conversations').select('mode').where('id', '=', c.id).executeTakeFirstOrThrow()).mode).toBe('ai');
      expect((await call(`/human-requests/${randomUUID()}/handled`, tokens.agent)).statusCode).toBe(404);
    });
  });

  describe('validate and take back', () => {
    it('confirms the order, takes the stock off, queues the confirmation, and does nothing the second time', async () => {
      const before = await stock();
      const id = await toValidateOrder(2);
      const c = await db.insertInto('conversations').values({ shop_id: shop.shopId, customer_id: shop.customerId }).returning('id').executeTakeFirst();
      expect((await call(`/orders/${id}/validate`, tokens.agent)).statusCode).toBe(403);
      const response = await call(`/orders/${id}/validate`, tokens.owner);
      expect(response.statusCode).toBe(200);
      const body = response.json() as { status: string; confirmationMessageId: string | null };
      expect(body.status).toBe('confirmed');
      expect(await stock()).toBe(before - 2);
      const message = await db.selectFrom('messages').selectAll().where('id', '=', body.confirmationMessageId!).executeTakeFirstOrThrow();
      expect(message).toMatchObject({ conversation_id: c!.id, is_template: true, sender: 'ai' });
      expect(message.body).toContain('تأكد');
      expect((await db.selectFrom('order_events').select('kind').where('order_id', '=', id).execute()).map((e) => e.kind)).toEqual(['validated']);
      expect((await call(`/orders/${id}/validate`, tokens.owner)).statusCode).toBe(200);
      expect(await stock()).toBe(before - 2);
      await db.deleteFrom('conversations').where('id', '=', c!.id).execute();
    });

    it('takes a validation back: status, stock, history, activity and unsent confirmation', async () => {
      const before = await stock();
      const id = await toValidateOrder(1);
      const c = await db.insertInto('conversations').values({ shop_id: shop.shopId, customer_id: shop.customerId }).returning('id').executeTakeFirst();
      const { confirmationMessageId } = (await call(`/orders/${id}/validate`, tokens.owner)).json() as { confirmationMessageId: string };
      const undone = await call(`/orders/${id}/undo-validation`, tokens.owner);
      expect(undone.statusCode).toBe(200);
      expect(undone.json()).toMatchObject({ status: 'to_validate', confirmationSent: false });
      expect(await stock()).toBe(before);
      expect(await db.selectFrom('order_events').select('id').where('order_id', '=', id).execute()).toEqual([]);
      expect(await db.selectFrom('messages').select('id').where('id', '=', confirmationMessageId).execute()).toEqual([]);
      expect(await db.selectFrom('activity_events').select('id').where('order_id', '=', id).execute()).toEqual([]);
      expect((await call(`/orders/${id}/undo-validation`, tokens.owner)).statusCode).toBe(409);
      await db.deleteFrom('conversations').where('id', '=', c!.id).execute();
    });

    it('keeps a confirmation that already left WhatsApp, and says so', async () => {
      const id = await toValidateOrder(1);
      const c = await db.insertInto('conversations').values({ shop_id: shop.shopId, customer_id: shop.customerId }).returning('id').executeTakeFirst();
      const { confirmationMessageId } = (await call(`/orders/${id}/validate`, tokens.owner)).json() as { confirmationMessageId: string };
      await db.updateTable('messages').set({ wa_message_id: `wamid.${randomUUID()}`, status: 'sent' }).where('id', '=', confirmationMessageId).execute();
      const undone = await call(`/orders/${id}/undo-validation`, tokens.owner);
      expect(undone.json()).toMatchObject({ status: 'to_validate', confirmationSent: true });
      await db.deleteFrom('conversations').where('id', '=', c!.id).execute();
    });

    it('writes the confirmation as a plain text, in darija and Arabic letters, whatever language she was detected in, while the 24-hour window is open', async () => {
      const id = await toValidateOrder(1);
      const c = await db.insertInto('conversations').values({ shop_id: shop.shopId, customer_id: shop.customerId, language: 'darija_latin', last_customer_message_at: new Date() }).returning('id').executeTakeFirst();
      const { confirmationMessageId } = (await call(`/orders/${id}/validate`, tokens.owner)).json() as { confirmationMessageId: string };
      const message = await db.selectFrom('messages').select(['body', 'is_template', 'payload']).where('id', '=', confirmationMessageId).executeTakeFirstOrThrow();
      expect(message.is_template).toBe(false);
      expect(message.body).toMatch(/^الطلب ديالكم #\d+ تأكد/);
      expect(message.payload).toMatchObject({ notice: 'confirmed' });
      expect(message.payload).not.toHaveProperty('template');
      await db.deleteFrom('conversations').where('id', '=', c!.id).execute();
    });

    it('sends the template, with the order filled in, when the window is closed', async () => {
      const id = await toValidateOrder(1);
      const c = await db.insertInto('conversations').values({ shop_id: shop.shopId, customer_id: shop.customerId, language: 'darija_latin', last_customer_message_at: new Date(Date.now() - 30 * 3600_000) }).returning('id').executeTakeFirst();
      const { confirmationMessageId } = (await call(`/orders/${id}/validate`, tokens.owner)).json() as { confirmationMessageId: string };
      const message = await db.selectFrom('messages').select(['body', 'is_template', 'payload']).where('id', '=', confirmationMessageId).executeTakeFirstOrThrow();
      expect(message.is_template).toBe(true);
      expect(message.body).toContain('تأكد');
      expect(message.payload).toMatchObject({ notice: 'confirmed', template: { name: 'order_confirmation_ar', language: 'ar', params: [expect.any(String), expect.any(String)] } });
      await db.deleteFrom('conversations').where('id', '=', c!.id).execute();
    });

    it('tells the customer once when her order is shipped, with the courier', async () => {
      const id = await shop.order('confirmed');
      const c = await db.insertInto('conversations').values({ shop_id: shop.shopId, customer_id: shop.customerId, language: 'french', last_customer_message_at: new Date() }).returning('id').executeTakeFirst();
      expect((await call(`/orders/${id}/status`, tokens.owner, { to: 'preparing' })).statusCode).toBe(200);
      expect(await db.selectFrom('messages').select('id').where('conversation_id', '=', c!.id).where(sql<boolean>`payload ->> 'notice' = 'shipped'`).execute()).toHaveLength(0);
      expect((await call(`/orders/${id}/status`, tokens.owner, { to: 'shipped' })).statusCode).toBe(200);
      const notices = await db.selectFrom('messages').select(['body', 'sender']).where('conversation_id', '=', c!.id).where(sql<boolean>`payload ->> 'notice' = 'shipped'`).execute();
      expect(notices).toHaveLength(1);
      expect(notices[0]).toMatchObject({ sender: 'ai' });
      expect(notices[0]?.body).toMatch(/^الطلب ديالكم #\d+ تصيفط/);
      await db.deleteFrom('conversations').where('id', '=', c!.id).execute();
    });

    it('answers 409 when the order changed since the seller saw it', async () => {
      const id = await toValidateOrder(1);
      expect((await call(`/orders/${id}/validate`, tokens.owner, { expectedVersion: 99 })).statusCode).toBe(409);
    });
  });

  describe('status and courier', () => {
    it('gives the order the courier serving its city when it leaves for preparation', async () => {
      const second = await db.insertInto('couriers').values({ shop_id: shop.shopId, name: 'Rapide Souss', served_cities: ['Agadir'], sort_order: 2 }).returning('id').executeTakeFirstOrThrow();
      const id = await shop.order('confirmed');
      const response = await call(`/orders/${id}/status`, tokens.owner, { to: 'preparing' });
      expect(response.statusCode).toBe(200);
      const row = await db.selectFrom('orders').select(['status', 'courier_id']).where('id', '=', id).executeTakeFirstOrThrow();
      expect(row).toEqual({ status: 'preparing', courier_id: second.id });
      expect((await db.selectFrom('order_events').select('kind').where('order_id', '=', id).orderBy('seq').execute()).map((e) => e.kind)).toEqual(['courier_assigned', 'status_changed']);
    });

    it('chooses a courier by hand, and refuses a courier of another shop', async () => {
      const id = await shop.order('confirmed');
      expect((await call(`/orders/${id}/courier`, tokens.owner, { courierId: shop.courierId })).statusCode).toBe(200);
      expect((await db.selectFrom('orders').select('courier_id').where('id', '=', id).executeTakeFirstOrThrow()).courier_id).toBe(shop.courierId);
      expect((await call(`/orders/${id}/courier`, tokens.owner, { courierId: randomUUID() })).statusCode).toBe(404);
      expect((await call(`/orders/${id}/courier`, tokens.agent, { courierId: shop.courierId })).statusCode).toBe(403);
    });
  });

  describe('an order entered by hand', () => {
    it('finds or creates the customer by her number and creates the order confirmed, with stock taken off', async () => {
      const before = await stock();
      const response = await call('/orders', tokens.owner, { shopId: shop.shopId, customerName: 'Salima Test', phone: '06 61 99 88 77', city: 'agadir', variantId });
      expect(response.statusCode).toBe(201);
      const created = response.json() as { id: string; number: number; status: string; totalDh: string };
      expect(created).toMatchObject({ status: 'confirmed', totalDh: '118.00' });
      expect(await stock()).toBe(before - 1);
      expect((await db.selectFrom('order_events').select('kind').where('order_id', '=', created.id).execute()).map((e) => e.kind)).toEqual(['created_manually']);
      const again = await call('/orders', tokens.owner, { shopId: shop.shopId, customerName: 'Salima Test', phone: '+212661998877', city: 'Agadir', variantId });
      expect(again.statusCode).toBe(201);
      expect((await db.selectFrom('customers').select('id').where('shop_id', '=', shop.shopId).where('phone', '=', '+212661998877').execute()).length).toBe(1);
    });

    it('refuses a wrong number (422), an unknown variant (422), an outsider or an agent (403)', async () => {
      const base = { shopId: shop.shopId, customerName: 'X', phone: '0661998877', city: 'Agadir', variantId };
      expect((await call('/orders', tokens.owner, { ...base, phone: '12345678' })).statusCode).toBe(422);
      expect((await call('/orders', tokens.owner, { ...base, variantId: randomUUID() })).statusCode).toBe(422);
      expect((await call('/orders', tokens.outsider, base)).statusCode).toBe(403);
      expect((await call('/orders', tokens.agent, base)).statusCode).toBe(403);
    });
  });
});
