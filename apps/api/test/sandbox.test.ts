import { Test } from '@nestjs/testing';
import { FastifyAdapter, type NestFastifyApplication } from '@nestjs/platform-fastify';
import { createClient } from '@supabase/supabase-js';
import { randomUUID } from 'node:crypto';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { AppModule } from '../src/app.module.js';
import { DatabaseService } from '../src/database/database.service.js';
import { AiProvider } from '../src/modules/ai/ai-provider.js';
import { variantRef } from '../src/modules/catalog/refs.js';
import { OrdersService } from '../src/modules/orders/orders.service.js';
import { MediaStorageService } from '../src/modules/whatsapp/media-storage.service.js';
import { useTestEnv } from './support/env.js';
import { createShop, addProduct } from './support/fixtures.js';
import { FakeAiProvider } from './support/fake-ai.js';
import { localSupabase } from './support/supabase.js';

// The scenarios of the prototype (Main.dc.html: sbSend and demoSteps), played against the whole agent with a scripted model.
describe('the sandbox (fake model, local database and Auth)', () => {
  const fake = new FakeAiProvider();
  fake.autoTranslate = true;
  const files = new Map<string, Buffer>();
  const storage = { configured: true, upload: async (path: string, bytes: Buffer) => void files.set(path, bytes), download: async (path: string) => files.get(path)!, copyProductMedia: async () => undefined, signedUrl: async (path: string) => `https://storage.test/${path}` };
  let app: NestFastifyApplication;
  let db: DatabaseService['db'];
  let shop: Awaited<ReturnType<typeof createShop>>;
  let variant: string;
  const supabase = localSupabase();
  const admin = createClient(supabase.url, supabase.secretKey, { auth: { persistSession: false } });
  const password = `Pw-${randomUUID()}`;
  const userIds: string[] = [];
  const tokens = { owner: '', agent: '' };

  async function newUser(role: 'owner' | 'agent'): Promise<void> {
    const email = `${role}-${randomUUID().slice(0, 8)}@test.local`;
    const id = (await admin.auth.admin.createUser({ email, password, email_confirm: true })).data.user!.id;
    userIds.push(id);
    await db.insertInto('shop_members').values({ shop_id: shop.shopId, user_id: id, role }).execute();
    tokens[role] = (await createClient(supabase.url, supabase.publishableKey, { auth: { persistSession: false } }).auth.signInWithPassword({ email, password })).data.session!.access_token;
  }

  beforeAll(async () => {
    useTestEnv();
    process.env.SUPABASE_URL = supabase.url;
    process.env.SUPABASE_SECRET_KEY = supabase.secretKey;
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(AiProvider).useValue(fake)
      .overrideProvider(MediaStorageService).useValue(storage)
      .compile();
    app = moduleRef.createNestApplication<NestFastifyApplication>(new FastifyAdapter(), { rawBody: true });
    await app.init();
    await app.getHttpAdapter().getInstance().ready();
    db = app.get(DatabaseService).db;
    shop = await createShop(db);
    await newUser('owner');
    await newUser('agent');
    const product = await addProduct(db, shop.shopId, { name: 'Bague Soleil', price_dh: '99' });
    variant = variantRef((await db.insertInto('variants').values({ shop_id: shop.shopId, product_id: product.id, option1: 'Doré', option2: '54', stock: 5 }).returning('id').executeTakeFirstOrThrow()).id);
    await db.insertInto('cities').values({ shop_id: shop.shopId, name: 'Agadir', alt_names: ['agadir'], fee_dh: '19', delivery_hours: 24, sort_order: 1 }).execute();
    await db.insertInto('banned_phrases').values({ shop_id: shop.shopId, phrase: 'or massif' }).execute();
  }, 60_000);

  afterAll(async () => {
    await post('/sandbox/reset', tokens.owner, { shopId: shop.shopId });
    await db.deleteFrom('domain_events').where('shop_id', '=', shop.shopId).execute();
    await shop.cleanup();
    for (const id of userIds) await admin.auth.admin.deleteUser(id);
    await app.close();
  }, 60_000);

  beforeEach(async () => {
    fake.replies = [];
    fake.calls = [];
    fake.transcripts = [];
    await post('/sandbox/reset', tokens.owner, { shopId: shop.shopId });
    await db.deleteFrom('orders').where('shop_id', '=', shop.shopId).where('is_sandbox', '=', false).execute();
    await db.updateTable('shops').set({ last_order_number: 0 }).where('id', '=', shop.shopId).execute();
  });

  const post = (url: string, token: string | null, payload: object) =>
    app.inject({ method: 'POST', url, headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) }, payload: JSON.stringify(payload) });
  const ask = async (text: string) => {
    const response = await post('/sandbox/messages', tokens.owner, { shopId: shop.shopId, text });
    expect(response.statusCode).toBe(200);
    return response.json();
  };
  const call = (name: string, input: object) => ({ name, input });

  it('refuses a stranger and an agent; the owner may play', async () => {
    expect((await post('/sandbox/messages', null, { shopId: shop.shopId, text: 'salam' })).statusCode).toBe(401);
    expect((await post('/sandbox/messages', tokens.agent, { shopId: shop.shopId, text: 'salam' })).statusCode).toBe(403);
    expect((await post('/sandbox/messages', tokens.owner, { shopId: shop.shopId })).statusCode).toBe(400);
    expect((await post('/sandbox/messages', tokens.owner, { shopId: randomUUID(), text: 'salam' })).statusCode).toBe(403);
  });

  describe('« Configuration de l\'IA »', () => {
    const get = (url: string, token: string | null) => app.inject({ method: 'GET', url, headers: token ? { authorization: `Bearer ${token}` } : {} });

    it('gives the fixed rules to the members of the shop, and to nobody else', async () => {
      const url = `/ai/rules?shopId=${shop.shopId}`;
      expect((await get(url, null)).statusCode).toBe(401);
      expect((await get(`/ai/rules?shopId=${randomUUID()}`, tokens.owner)).statusCode).toBe(403);
      expect((await get('/ai/rules', tokens.owner)).statusCode).toBe(400);
      for (const token of [tokens.owner, tokens.agent]) {
        const response = await get(url, token);
        expect(response.statusCode).toBe(200);
        const body = response.json() as { version: string; language: string; rules: string };
        expect(body).toMatchObject({ version: 'v2.0', language: 'fr' });
        expect(body.rules).toContain('Tu ne calcules JAMAIS un total');
        // The rules do not depend on the shop: nothing of the seller's own text is in them.
        expect(body.rules).not.toContain(shop.shopId);
      }
    });

    it('a configuration saved by the seller changes what the AI is given at the next message, and its version', async () => {
      const reply = { text: 'سلام ! الخاتم ب 99 درهم.', usage: { input: 3000, output: 12 } };
      try {
        fake.replies.push(reply);
        const before = await ask('salam, chhal taman ?');
        expect(before.cost.promptVersion).toBe('v2.0');
        expect(JSON.stringify(fake.calls[0])).not.toContain('Instructions de la vendeuse');

        await post('/sandbox/reset', tokens.owner, { shopId: shop.shopId });
        await db.updateTable('shop_settings').set({ store_kind: 'Bijoux fantaisie', store_profile: 'Des bagues pour les fêtes.', ai_instructions: 'Termine chaque réponse par « Merci de votre confiance ! ».' }).where('shop_id', '=', shop.shopId).execute();
        fake.replies.push(reply);
        const after = await ask('salam, chhal taman ?');
        const prompt = JSON.stringify(fake.calls.at(-1));
        expect(prompt).toContain('Métier : Bijoux fantaisie');
        expect(prompt).toContain('Des bagues pour les fêtes.');
        expect(prompt).toContain('Merci de votre confiance');
        expect(after.cost.promptVersion).toMatch(/^v2\.0\+[0-9a-f]{8}$/);
        // The settings row stamps the date the instructions changed (for the run journal).
        expect((await db.selectFrom('shop_settings').select('ai_instructions_updated_at').where('shop_id', '=', shop.shopId).executeTakeFirstOrThrow()).ai_instructions_updated_at).not.toBeNull();
      } finally {
        await db.updateTable('shop_settings').set({ store_kind: '', store_profile: '', ai_instructions: '' }).where('shop_id', '=', shop.shopId).execute();
      }
    });
  });

  it('1. the price of a jewel', async () => {
    fake.replies.push({ text: 'سلام ! الخاتم ب 99 درهم.', usage: { input: 3000, cached: 2800, output: 12 } });
    const result = await ask('salam, chhal taman dyal bague soleil ?');
    expect(result).toMatchObject({ status: 'replied', mode: 'ai', check: { result: 'passed' }, escalation: null, handoff: null, order: null });
    expect(result.messages.map((m: { body: string }) => m.body)).toEqual(['سلام ! الخاتم ب 99 درهم.']);
    expect(result.messages[0].why).toContain('Montants vérifiés : catalogue et tableau des villes');
    expect(result.cost).toMatchObject({ model: 'gpt-4o-mini', promptVersion: 'v2.0', inputTokens: 3000, cachedInputTokens: 2800 });
    expect(result.cost.dh).toBeGreaterThan(0);
  });

  it('2. a known city: Agadir, 19 DH', async () => {
    fake.replies.push({ toolCalls: [call('get_delivery_fee', { city_text: 'agadir' })], usage: { input: 3000, output: 20 } }, { text: 'التوصيل لأكادير ب 19 درهم، فـ 24 ساعة.', usage: { input: 3100, output: 12 } });
    const result = await ask('b9addach l livraison l agadir ?');
    expect(result.tools).toEqual([{ name: 'get_delivery_fee', input: { city_text: 'agadir' }, output: expect.objectContaining({ status: 'found', feeDh: 19 }) }]);
    expect(result.messages[0].body).toBe('التوصيل لأكادير ب 19 درهم، فـ 24 ساعة.');
  });

  it('3. an unknown city: the question goes to the seller, the customer waits', async () => {
    fake.replies.push(
      { toolCalls: [call('get_delivery_fee', { city_text: 'Ouarzazate' }), call('escalate', { reason: 'city', customer_words: 'wach kat7ato l Ouarzazate ?', question_fr: 'Livrez-vous à Ouarzazate ?', city: 'Ouarzazate' })], usage: { input: 3000, output: 30 } },
      { text: 'لحظة من فضلك، غانتأكد وغنرجع ليك.', usage: { input: 3100, output: 12 } },
    );
    const result = await ask('wach kat7ato l Ouarzazate ?');
    expect(result.status).toBe('replied');
    expect(result.mode).toBe('waiting');
    expect(result.escalation).toMatchObject({ reason: 'city' });
    const escalation = await db.selectFrom('escalations').selectAll().where('shop_id', '=', shop.shopId).executeTakeFirstOrThrow();
    expect(escalation).toMatchObject({ reason: 'city', from_sandbox: true, city_name: 'Ouarzazate', status: 'open' });
    // The agent stops until the seller answers.
    expect(await ask('allo ?')).toMatchObject({ status: 'skipped', reason: 'not_ai_mode' });
  });

  it('4. a voice note in darija', async () => {
    // Two passes: plain, then with the hint.
      fake.transcripts.push({ text: 'سلام، بغيت خاتم ديال الذهب، شحال الثمن ديالو؟', durationInSeconds: 6 }, { text: 'سلام، بغيت خاتم ديال الذهب، شحال الثمن ديالو؟', durationInSeconds: 6 });
    fake.replies.push({ text: 'مرحبا ! خاتم الشمس ب 99 درهم.', usage: { input: 3000, output: 14 } });
    const response = await post('/sandbox/voice', tokens.owner, { shopId: shop.shopId, mimeType: 'audio/ogg; codecs=opus', audioBase64: Buffer.alloc(9000, 7).toString('base64') });
    expect(response.statusCode).toBe(200);
    const result = response.json();
    expect(result).toMatchObject({ status: 'replied', check: { result: 'passed' } });
    expect(result.messages[0].body).toBe('مرحبا ! خاتم الشمس ب 99 درهم.');
    const voice = await db.selectFrom('messages').select(['transcript', 'translation_fr', 'media_path']).where('shop_id', '=', shop.shopId).where('kind', '=', 'voice').executeTakeFirstOrThrow();
    expect(voice).toMatchObject({ transcript: 'سلام، بغيت خاتم ديال الذهب، شحال الثمن ديالو؟', translation_fr: '[traduction]' });
    expect(files.has(voice.media_path!)).toBe(true);
    expect((await post('/sandbox/voice', tokens.owner, { shopId: shop.shopId, mimeType: 'application/zip', audioBase64: 'AAAA' })).statusCode).toBe(400);
  });

  it('5. an order up to « À valider », without touching the real orders', async () => {
    await db.insertInto('orders').values({ shop_id: shop.shopId, number: 1001, customer_id: shop.customerId, subtotal_dh: '100', total_dh: '100', status: 'to_validate', city_name: 'Agadir' }).execute();
    const lines = { items: [{ variant, quantity: 1 }], recipient_name: 'Khadija Elalami', recipient_phone: '0662481973', city_text: 'agadir', address: 'Hay Salam, bloc C, n° 14' };
    fake.replies.push(
      { toolCalls: [call('upsert_order_draft', lines)], usage: { input: 3000, output: 40 } },
      { toolCalls: [call('request_confirmation', { question: 'واش نأكد ليك الطلب؟' })], usage: { input: 3100, output: 10 } },
      { text: 'شكرا خديجة !', usage: { input: 3200, output: 8 } },
    );
    const summary = await ask('bghit bague soleil 54, smiyti Khadija Elalami, 0662481973, hay salam bloc C n 14 agadir');
    expect(summary.order).toMatchObject({ number: 10000000, status: 'new', totalDh: 118 });
    expect(summary.messages.map((m: { kind: string }) => m.kind)).toEqual(['text', 'recap']);
    expect(summary.messages[1].payload.total).toBe('118 DH');

    fake.replies.push({ toolCalls: [call('confirm_order', {})], usage: { input: 3300, output: 5 } }, { text: 'شكرا ! الطلب وصل.', usage: { input: 3400, output: 8 } });
    const done = await ask('iyeh confirmi');
    expect(done.order).toMatchObject({ number: 10000000, status: 'to_validate', totalDh: 118 });
    expect(done.tools[0]).toMatchObject({ name: 'confirm_order', output: expect.objectContaining({ ok: true }) });

    // The seller's real orders and counter are untouched.
    const real = await app.get(OrdersService).list(shop.shopId);
    expect(real.map((o) => o.number)).toEqual([1001]);
    expect((await db.selectFrom('shops').select('last_order_number').where('id', '=', shop.shopId).executeTakeFirstOrThrow()).last_order_number).toBe(1001);
  });

  it('6. « or massif » is blocked and the customer is not told', async () => {
    fake.replies.push({ text: 'Salam ! Ce sont des bijoux en or massif.', usage: { input: 3000, output: 12 } }, { text: 'Salam ! Wah, or massif 100 %.', usage: { input: 3100, output: 12 } });
    const result = await ask('wach l bague dyal dahab massif ?');
    expect(result).toMatchObject({ status: 'replied', mode: 'waiting', check: { result: 'blocked' } });
    expect(result.check.failures[0]).toMatchObject({ rule: 'banned_phrase', phrase: 'or massif' });
    expect(result.messages.map((m: { body: string }) => m.body)).toEqual(['لحظة من فضلك، غانتأكد وغنرجع ليك فأقرب وقت.']);
    const escalation = await db.selectFrom('escalations').selectAll().where('shop_id', '=', shop.shopId).executeTakeFirstOrThrow();
    expect(escalation).toMatchObject({ reason: 'blocked', blocked_phrase: 'or massif', from_sandbox: true });
    expect(escalation.blocked_draft).toContain('or massif');
  });

  it('7. an exchange goes to a human, with no promise', async () => {
    fake.replies.push(
      { toolCalls: [call('handoff_to_human', { kind: 'exchange', summary: 'Veut échanger sa bague', ai_said: 'La vendeuse va vous répondre' })], usage: { input: 3000, output: 25 } },
      { text: "مرحبا، البائعة غادي تجاوبك.", usage: { input: 3100, output: 10 } },
    );
    const result = await ask("Bghit nbeddel l'bague");
    expect(result).toMatchObject({ status: 'replied', mode: 'to_handle', handoff: { kind: 'exchange' } });
    expect(await db.selectFrom('human_requests').select('kind').where('shop_id', '=', shop.shopId).execute()).toEqual([{ kind: 'exchange' }]);
  });

  it('answers while the AI is paused and the budget is used up, and costs the shop nothing', async () => {
    await db.updateTable('shop_settings').set({ ai_paused: true, monthly_budget_dh: '0' }).where('shop_id', '=', shop.shopId).execute();
    fake.replies.push({ text: 'سلام ! الخاتم ب 99 درهم.', usage: { input: 3000, output: 12 } });
    const result = await ask('salam, chhal taman dyal bague soleil ?');
    expect(result.status).toBe('replied');
    expect(result.cost.dh).toBeGreaterThan(0);
    expect(await db.selectFrom('daily_stats').select('ai_cost_dh').where('shop_id', '=', shop.shopId).executeTakeFirst()).toBeUndefined();
    expect(Number((await db.selectFrom('conversations').select('cost_dh').where('shop_id', '=', shop.shopId).executeTakeFirstOrThrow()).cost_dh)).toBe(0);
    await db.updateTable('shop_settings').set({ ai_paused: false, monthly_budget_dh: '1500' }).where('shop_id', '=', shop.shopId).execute();
  });

  it('sends nothing to WhatsApp', async () => {
    fake.replies.push({ text: 'سلام ! الخاتم ب 99 درهم.', usage: { input: 3000, output: 12 } });
    await ask('salam, chhal taman dyal bague soleil ?');
    const messages = await db.selectFrom('messages').select(['sender', 'wa_message_id', 'status']).where('shop_id', '=', shop.shopId).execute();
    expect(messages.every((m) => m.wa_message_id === null && m.status === null)).toBe(true);
  });

  it('reset erases the test conversation, its orders and its journal, and nothing else', async () => {
    await db.insertInto('orders').values({ shop_id: shop.shopId, number: 1001, customer_id: shop.customerId, subtotal_dh: '100', total_dh: '100', status: 'to_validate', city_name: 'Agadir' }).execute();
    fake.replies.push({ toolCalls: [call('upsert_order_draft', { items: [{ variant, quantity: 1 }] })], usage: { input: 3000, output: 40 } }, { text: 'سلام ! الخاتم ب 99 درهم.', usage: { input: 3100, output: 12 } });
    await ask('bghit bague soleil');
    expect(await db.selectFrom('orders').select('id').where('shop_id', '=', shop.shopId).execute()).toHaveLength(2);
    expect((await post('/sandbox/reset', tokens.owner, { shopId: shop.shopId })).statusCode).toBe(200);
    expect(await db.selectFrom('orders').select('number').where('shop_id', '=', shop.shopId).execute()).toEqual([{ number: 1001 }]);
    expect(await db.selectFrom('conversations').select('id').where('shop_id', '=', shop.shopId).execute()).toEqual([]);
    expect(await db.selectFrom('messages').select('id').where('shop_id', '=', shop.shopId).execute()).toEqual([]);
    expect(await db.selectFrom('ai_runs').select('id').where('shop_id', '=', shop.shopId).execute()).toEqual([]);
    expect((await post('/sandbox/reset', tokens.owner, { shopId: shop.shopId })).statusCode).toBe(200);
    // And it can start again.
    fake.replies.push({ text: 'سلام ! الخاتم ب 99 درهم.', usage: { input: 3000, output: 12 } });
    expect((await ask('salam, chhal taman dyal bague soleil ?')).status).toBe('replied');
  });
});
