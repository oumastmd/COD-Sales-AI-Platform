import { Test } from '@nestjs/testing';
import { FastifyAdapter, type NestFastifyApplication } from '@nestjs/platform-fastify';
import { createClient } from '@supabase/supabase-js';
import { sql } from 'kysely';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { AppModule } from '../src/app.module.js';
import { DatabaseService } from '../src/database/database.service.js';
import { AiProvider } from '../src/modules/ai/ai-provider.js';
import { variantRef } from '../src/modules/catalog/refs.js';
import * as meta from './fake-meta/payloads.js';
import { startFakeGraph, type FakeGraph } from './fake-meta/graph-server.js';
import { TEST_APP_SECRET, useTestEnv } from './support/env.js';
import { createShop, addProduct } from './support/fixtures.js';
import { FakeAiProvider } from './support/fake-ai.js';
import { localSupabase } from './support/supabase.js';

const JPEG = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(60, 2), Buffer.from([0xff, 0xd9])]);

describe('a whole conversation, from the webhook to the fake Meta (queue, fake model, local storage)', () => {
  const fake = new FakeAiProvider();
  fake.autoTranslate = true;
  let app: NestFastifyApplication;
  let graph: FakeGraph;
  let db: DatabaseService['db'];
  let shop: Awaited<ReturnType<typeof createShop>>;
  let variant: string;
  let photoPath: string;
  const phoneNumberId = `sim-conv-${Date.now()}`;
  const from = '212611002233';
  const storage = () => createClient(localSupabase().url, localSupabase().secretKey, { auth: { persistSession: false } }).storage;

  beforeAll(async () => {
    useTestEnv({ queue: true });
    graph = await startFakeGraph('t');
    process.env.WHATSAPP_ACCESS_TOKEN = 't';
    process.env.WHATSAPP_GRAPH_BASE_URL = graph.baseUrl;
    process.env.SUPABASE_URL = localSupabase().url;
    process.env.SUPABASE_SECRET_KEY = localSupabase().secretKey;
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).overrideProvider(AiProvider).useValue(fake).compile();
    app = moduleRef.createNestApplication<NestFastifyApplication>(new FastifyAdapter(), { rawBody: true });
    await app.init();
    await app.getHttpAdapter().getInstance().ready();
    db = app.get(DatabaseService).db;
    shop = await createShop(db);
    await db.insertInto('whatsapp_channels').values({ shop_id: shop.shopId, phone_number_id: phoneNumberId }).execute();
    const product = await addProduct(db, shop.shopId, { name: 'Bague Soleil', price_dh: '99' });
    photoPath = `${shop.shopId}/${product.id}/photo.jpg`;
    await storage().from('product-media').upload(photoPath, JPEG, { contentType: 'image/jpeg', upsert: true });
    const v = await db.insertInto('variants').values({ shop_id: shop.shopId, product_id: product.id, option1: 'Doré', option2: '54', stock: 5, photo_path: photoPath }).returning('id').executeTakeFirstOrThrow();
    variant = variantRef(v.id);
    await db.insertInto('cities').values({ shop_id: shop.shopId, name: 'Agadir', alt_names: ['agadir'], fee_dh: '19', delivery_hours: 24, sort_order: 1 }).execute();
  }, 60_000);

  afterAll(async () => {
    const conversations = await db.selectFrom('conversations').select('id').where('shop_id', '=', shop.shopId).execute();
    const files = await db.selectFrom('messages').select('media_path').where('shop_id', '=', shop.shopId).where('media_path', 'is not', null).execute();
    await storage().from('chat-media').remove(files.map((f) => f.media_path!));
    await storage().from('product-media').remove([photoPath]);
    await db.deleteFrom('whatsapp_webhook_events').where('shop_id', '=', shop.shopId).execute();
    await db.deleteFrom('domain_events').where('shop_id', '=', shop.shopId).execute();
    await db.deleteFrom('escalations').where('shop_id', '=', shop.shopId).execute();
    await db.deleteFrom('ai_runs').where('shop_id', '=', shop.shopId).execute();
    if (conversations.length > 0) await db.updateTable('conversations').set({ active_order_id: null }).where('shop_id', '=', shop.shopId).execute();
    await db.deleteFrom('orders').where('shop_id', '=', shop.shopId).execute();
    await db.deleteFrom('customers').where('shop_id', '=', shop.shopId).where('wa_id', '=', from).execute();
    await shop.cleanup();
    await app.close();
    await graph.close();
  }, 60_000);

  async function customerWrites(text: string): Promise<void> {
    const { body, signature } = meta.sign(meta.text({ phoneNumberId, from }, text), TEST_APP_SECRET);
    const response = await app.inject({ method: 'POST', url: '/webhooks/whatsapp', headers: { 'content-type': 'application/json', 'x-hub-signature-256': signature }, payload: body });
    expect(response.statusCode).toBe(200);
  }
  /** Waits until the shop's side of the conversation has this many messages sent to the fake Meta. */
  async function waitForSent(count: number): Promise<void> {
    const start = Date.now();
    while (graph.sent.length < count) {
      if (Date.now() - start > 60_000) {
        const runs = await db.selectFrom('ai_runs').select(['check_result', 'check_detail', 'tools']).where('shop_id', '=', shop.shopId).execute();
        const escalations = await db.selectFrom('escalations').select(['reason', 'blocked_phrase', 'question_fr']).where('shop_id', '=', shop.shopId).execute();
        const jobs = await sql`select name, state, retry_count, left(output::text, 200) as output, start_after from pgboss.job where created_on > now() - interval '2 minutes' order by created_on`.execute(db);
        const messages = await db.selectFrom('messages').select(['sender', 'kind', 'body']).where('shop_id', '=', shop.shopId).orderBy('created_at').orderBy('seq').execute();
        throw new Error(`only ${graph.sent.length} message(s) reached the fake Meta, expected ${count}\n${JSON.stringify({ runs, escalations, replies: fake.replies.length, messages, jobs: jobs.rows }, null, 1)}`);
      }
      await new Promise((resolve) => setTimeout(resolve, 250));
    }
    // Let the send job write the wamid back.
    await new Promise((resolve) => setTimeout(resolve, 400));
  }

  it('goes from « bonjour » to an order « À valider », every reply checked, explained and priced', async () => {
    fake.replies.push(
      // 1. price + photo
      { toolCalls: [{ name: 'send_media', input: { variant, kind: 'photo' } }], usage: { input: 3000, cached: 0, output: 30 } },
      { text: 'سلام ! الخاتم ب 99 درهم. هادي الصورة ديالو.', usage: { input: 3100, cached: 2900, output: 25 } },
      // 2. delivery + total
      { toolCalls: [{ name: 'get_delivery_fee', input: { city_text: 'agadir' } }, { name: 'compute_total', input: { items: [{ variant, quantity: 1 }], city_text: 'agadir' } }], usage: { input: 3300, cached: 2900, output: 40 } },
      { text: 'التوصيل لأكادير ب 19 درهم، المجموع 118 درهم.', usage: { input: 3500, cached: 2900, output: 20 } },
      // 3. the customer gives her details: draft + summary
      { toolCalls: [{ name: 'upsert_order_draft', input: { items: [{ variant, quantity: 1 }], recipient_name: 'Khadija Elalami', recipient_phone: '0662481973', city_text: 'agadir', address: 'Hay Salam, bloc C, n° 14' } }], usage: { input: 3600, cached: 2900, output: 60 } },
      { toolCalls: [{ name: 'request_confirmation', input: { question: 'واش نأكد ليك الطلب؟' } }], usage: { input: 3900, cached: 3000, output: 15 } },
      { text: 'شكرا خديجة، هاك الملخص.', usage: { input: 4000, cached: 3000, output: 15 } },
      // 4. her « oui »
      { toolCalls: [{ name: 'confirm_order', input: {} }], usage: { input: 4100, cached: 3000, output: 5 } },
      { text: 'شكرا ! الطلب وصل، غادي نتصلو بيك باش نأكدو التوصيل.', usage: { input: 4200, cached: 3000, output: 25 } },
    );

    await customerWrites('salam, chhal taman dyal bague soleil ?');
    await waitForSent(2);
    expect(graph.sent[0]?.body).toMatchObject({ type: 'image', image: { link: expect.stringContaining('/chat-media/') } });
    expect(graph.sent[1]?.body).toMatchObject({ type: 'text', text: { body: 'سلام ! الخاتم ب 99 درهم. هادي الصورة ديالو.' } });

    await customerWrites('ana f agadir, b9addach l livraison ?');
    await waitForSent(3);
    expect(graph.sent[2]?.body.text.body).toBe('التوصيل لأكادير ب 19 درهم، المجموع 118 درهم.');

    await customerWrites('bghit bague soleil doré 54, smiyti Khadija Elalami, 0662481973, hay salam, bloc C, n° 14, agadir');
    await waitForSent(5);
    expect(graph.sent[3]?.body.text.body).toBe('شكرا خديجة، هاك الملخص.');
    expect(graph.sent[4]?.body.text.body).toContain('المجموع : 118 DH');
    expect(graph.sent[4]?.body.text.body).toContain('واش نأكد ليك الطلب؟');

    await customerWrites('iyeh confirmi');
    await waitForSent(6);
    expect(graph.sent[5]?.body.text.body).toContain('الطلب وصل');

    // The order is with the seller, and its history says who did it.
    const order = await db.selectFrom('orders').selectAll().where('shop_id', '=', shop.shopId).executeTakeFirstOrThrow();
    expect(order).toMatchObject({ status: 'to_validate', total_dh: '118.00', city_name: 'Agadir', recipient_phone: '+212662481973', is_sandbox: false });
    const history = await db.selectFrom('order_events').select(['actor', 'kind', 'to_status']).where('order_id', '=', order.id).orderBy('seq').execute();
    expect(history).toEqual([{ actor: 'ai', kind: 'created', to_status: null }, { actor: 'ai', kind: 'status_changed', to_status: 'to_validate' }]);

    // Every AI message has its explanation, and the photo was copied next to the conversation's media.
    const messages = await db.selectFrom('messages').select(['kind', 'sender', 'body', 'why', 'media_path', 'wa_message_id', 'status']).where('shop_id', '=', shop.shopId).orderBy('created_at').orderBy('seq').execute();
    const ai = messages.filter((m) => m.sender === 'ai');
    expect(ai.map((m) => m.kind)).toEqual(['image', 'text', 'text', 'text', 'recap', 'text']);
    expect(ai.every((m) => m.wa_message_id !== null && m.status === 'sent')).toBe(true);
    expect(ai[1]?.why).toEqual(expect.arrayContaining(['photo_sent', 'amounts_verified']));
    expect(ai[2]?.why).toEqual(expect.arrayContaining(['delivery_fee|Agadir|19|24', 'total_computed|118']));
    expect(ai[4]?.why).toContain('recap_server');
    expect(ai[5]?.why).toContain(`order_submitted|${order.number}`);
    const photo = ai[0]!;
    expect(photo.media_path).toMatch(new RegExp(`^${shop.shopId}/[0-9a-f-]{36}/[0-9a-f-]{36}\\.jpg$`));
    const { data } = await storage().from('chat-media').download(photo.media_path!);
    expect(data?.size).toBe(JPEG.length);

    // Four turns, four journal lines, each pointing at its message, and their cost is on the conversation and the day.
    const runs = await db.selectFrom('ai_runs').select(['purpose', 'check_result', 'message_id', 'prompt_version', 'cost_dh', 'tools']).where('shop_id', '=', shop.shopId).where('purpose', '=', 'agent').execute();
    expect(runs).toHaveLength(4);
    expect(runs.every((r) => r.check_result === 'passed' && r.message_id !== null && r.prompt_version === 'v2.1' && Number(r.cost_dh) > 0)).toBe(true);
    // Nothing translates what the customer writes into French: no task, no call, no cost line.
    expect((await sql<{ n: string }>`select count(*)::text as n from pgboss.job where name = 'translate-message'`.execute(db)).rows[0]?.n).toBe('0');
    expect(await db.selectFrom('ai_runs').select('id').where('shop_id', '=', shop.shopId).where('purpose', '=', 'translation').execute()).toEqual([]);
    expect(await db.selectFrom('messages').select('id').where('shop_id', '=', shop.shopId).where('translation_fr', 'is not', null).execute()).toEqual([]);
    const conversation = await db.selectFrom('conversations').select(['language', 'cost_dh', 'active_order_id']).where('shop_id', '=', shop.shopId).executeTakeFirstOrThrow();
    expect(conversation).toMatchObject({ language: 'darija_latin', active_order_id: order.id });
    expect(Number(conversation.cost_dh)).toBeGreaterThan(0);
    const day = await db.selectFrom('daily_stats').select('ai_cost_dh').where('shop_id', '=', shop.shopId).executeTakeFirstOrThrow();
    expect(Number(day.ai_cost_dh)).toBeGreaterThan(0);
  }, 300_000);
  it('still answers when the photo of a variant is missing from the storage: the text goes out without it', async () => {
    const missing = `${shop.shopId}/missing/photo.jpg`;
    await db.updateTable('variants').set({ photo_path: missing }).where('shop_id', '=', shop.shopId).execute();
    const before = graph.sent.length;
    fake.replies.push(
      { toolCalls: [{ name: 'send_media', input: { variant, kind: 'photo' } }], usage: { input: 3000, cached: 0, output: 30 } },
      { text: 'سلام ! الخاتم ب 99 درهم.', usage: { input: 3100, cached: 2900, output: 25 } },
    );
    await customerWrites('salam, chhal taman dyal bague soleil w tswira ?');
    await waitForSent(before + 1);
    expect(graph.sent.slice(before).map((m) => m.body.type)).toEqual(['text']);
    await db.updateTable('variants').set({ photo_path: photoPath }).where('shop_id', '=', shop.shopId).execute();
  }, 120_000);
});
