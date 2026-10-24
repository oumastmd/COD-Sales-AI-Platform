import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { DatabaseService } from '../src/database/database.service.js';
import { ProcessWebhookHandler } from '../src/modules/whatsapp/process-webhook.handler.js';
import * as meta from './fake-meta/payloads.js';
import { TEST_APP_SECRET, useTestEnv } from './support/env.js';
import { createShop } from './support/fixtures.js';

const wait = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

describe('recording of inbound messages (simulator, local database)', () => {
  let app: NestFastifyApplication;
  let db: DatabaseService['db'];
  let shop: Awaited<ReturnType<typeof createShop>>;
  let handler: ProcessWebhookHandler;
  const phoneNumberId = `sim-in-${Date.now()}`;
  const rania = { phoneNumberId, from: '212611111111', profileName: 'Rania' };
  const nora = { phoneNumberId, from: '212622222222', profileName: 'Nora' };
  const adExternalId = `ad-${Date.now()}`;
  let adId: string;

  beforeAll(async () => {
    useTestEnv();
    app = await createApp();
    await app.init();
    await app.getHttpAdapter().getInstance().ready();
    db = app.get(DatabaseService).db;
    handler = app.get(ProcessWebhookHandler);
    shop = await createShop(db);
    await db.insertInto('whatsapp_channels').values({ shop_id: shop.shopId, phone_number_id: phoneNumberId }).execute();
    const ad = await db
      .insertInto('ads')
      .values({ shop_id: shop.shopId, name: 'Bague Soleil', network: 'instagram', format: 'reel', launched_on: '2026-10-01', external_id: adExternalId })
      .returning('id')
      .executeTakeFirstOrThrow();
    adId = ad.id;
  });
  afterAll(async () => {
    await db.deleteFrom('whatsapp_webhook_events').where('shop_id', '=', shop.shopId).execute();
    await shop.cleanup();
    await app.close();
  });

  /** Sends the webhook through the real route, then processes it as the job would (the queue is off in this suite). */
  async function receive(payload: unknown): Promise<string> {
    const { body, signature } = meta.sign(payload, TEST_APP_SECRET);
    const response = await app.inject({ method: 'POST', url: '/webhooks/whatsapp', headers: { 'content-type': 'application/json', 'x-hub-signature-256': signature }, payload: body });
    expect(response.statusCode).toBe(200);
    const event = await db.selectFrom('whatsapp_webhook_events').select('id').where('shop_id', '=', shop.shopId).orderBy('received_at', 'desc').limit(1).executeTakeFirstOrThrow();
    await handler.handle({ eventId: event.id });
    return event.id;
  }
  const conversationOf = async (waId: string) => {
    const customer = await db.selectFrom('customers').selectAll().where('shop_id', '=', shop.shopId).where('wa_id', '=', waId).executeTakeFirstOrThrow();
    const conversation = await db.selectFrom('conversations').selectAll().where('customer_id', '=', customer.id).executeTakeFirstOrThrow();
    const messages = await db.selectFrom('messages').selectAll().where('conversation_id', '=', conversation.id).orderBy('created_at').orderBy('seq').execute();
    return { customer, conversation, messages };
  };

  it('creates the customer and the conversation, and stores a text message', async () => {
    const eventId = await receive(meta.text(rania, 'Salam, bch7al hadi ?'));
    const { customer, conversation, messages } = await conversationOf(rania.from);
    expect(customer).toMatchObject({ name: 'Rania', wa_id: rania.from });
    expect(conversation).toMatchObject({ mode: 'ai', unread_count: 1 });
    expect(conversation.last_customer_message_at).not.toBeNull();
    const channel = await db.selectFrom('whatsapp_channels').select('id').where('phone_number_id', '=', phoneNumberId).executeTakeFirstOrThrow();
    expect(conversation.channel_id).toBe(channel.id); // replies leave from the number she wrote to
    expect(messages).toMatchObject([{ kind: 'text', sender: 'customer', body: 'Salam, bch7al hadi ?', status: null }]);
    expect(messages[0]?.wa_message_id).toMatch(/^wamid\./);
    const event = await db.selectFrom('whatsapp_webhook_events').select('processed_at').where('id', '=', eventId).executeTakeFirstOrThrow();
    expect(event.processed_at).not.toBeNull();
  });

  it('keeps one conversation per customer and counts what she sent', async () => {
    await receive(meta.text(rania, 'Wach kayn f 54 ?'));
    const { conversation, messages } = await conversationOf(rania.from);
    expect(messages).toHaveLength(2);
    expect(conversation.unread_count).toBe(2);
    const second = await receive(meta.text(nora, 'Bonjour'));
    expect(second).toBeTruthy();
    expect((await conversationOf(nora.from)).conversation.unread_count).toBe(1);
  });

  it('stores every kind of message, with the Meta media id for the download (step 6)', async () => {
    const cara = { phoneNumberId, from: '212633333333', profileName: 'Cara' };
    await receive(meta.voice(cara, 'media-v'));
    await receive(meta.image(cara, 'Ma bague', 'media-i'));
    await receive(meta.video(cara, 'media-vid'));
    await receive(meta.location(cara, 30.4, -9.6));
    const { messages } = await conversationOf(cara.from);
    expect(messages.map((m) => m.kind)).toEqual(['voice', 'image', 'video', 'location']);
    expect(messages[0]).toMatchObject({ duration_seconds: null, transcript: null, media_path: null, payload: { wa_media_id: 'media-v', wa_mime_type: 'audio/ogg; codecs=opus' } });
    expect(messages[1]).toMatchObject({ body: 'Ma bague', payload: { wa_media_id: 'media-i' } });
    expect(messages[3]?.payload).toMatchObject({ latitude: 30.4, longitude: -9.6 });
  });

  it('keeps a type it cannot show as « unsupported » rather than losing it', async () => {
    const sticker = meta.text({ ...rania, from: '212644444444' }, 'x');
    const message = (sticker.entry[0]!.changes[0]!.value as unknown as { messages: Record<string, unknown>[] }).messages[0]!;
    message.type = 'sticker';
    delete message.text;
    await receive(sticker);
    const { messages } = await conversationOf('212644444444');
    expect(messages).toMatchObject([{ kind: 'unsupported', payload: { wa_type: 'sticker' } }]);
  });

  it('stores a webhook received twice once, and counts it once', async () => {
    const payload = meta.text({ ...rania, from: '212655555555' }, 'Une seule fois');
    await receive(payload);
    await receive(payload);
    const { conversation, messages } = await conversationOf('212655555555');
    expect(messages).toHaveLength(1);
    expect(conversation.unread_count).toBe(1);
  });

  it('processing the same stored webhook again changes nothing', async () => {
    const eventId = await receive(meta.text({ ...rania, from: '212666666666' }, 'Replay'));
    await handler.handle({ eventId });
    expect((await conversationOf('212666666666')).messages).toHaveLength(1);
  });

  it('links a message from an ad to its ad, with the ad line before it and the free window', async () => {
    const dana = { phoneNumberId, from: '212677777777', profileName: 'Dana' };
    await receive(meta.adReply(dana, adExternalId));
    await receive(meta.text(dana, 'Et en argenté ?'));
    const { conversation, messages } = await conversationOf(dana.from);
    expect(conversation.ad_id).toBe(adId);
    expect(messages.map((m) => `${m.kind}${m.system_event ? ':' + m.system_event : ''}`)).toEqual(['system:ad_arrival', 'text', 'text']);
    expect(messages[0]?.payload).toEqual({ ad_id: adId });
    expect(messages[1]?.payload).toMatchObject({ referral: { source_id: adExternalId } });
    const hours = (conversation.free_until!.getTime() - messages[1]!.created_at.getTime()) / 3600_000;
    expect(Math.round(hours)).toBe(72);
  });

  it('records an unknown ad without linking it', async () => {
    const eve = { phoneNumberId, from: '212688888888' };
    await receive(meta.adReply(eve, 'ad-nobody-knows'));
    const { conversation, messages } = await conversationOf(eve.from);
    expect(conversation.ad_id).toBeNull();
    expect(messages.map((m) => m.kind)).toEqual(['text']);
  });

  it('records the event for the agents', async () => {
    const { conversation } = await conversationOf(rania.from);
    const events = await db.selectFrom('domain_events').select(['type', 'actor']).where('subject_id', '=', conversation.id).execute();
    expect(events).toEqual([{ type: 'MessageReceived', actor: 'customer' }, { type: 'MessageReceived', actor: 'customer' }]);
  });
});

describe('from the webhook to the database through the queue (end to end)', () => {
  it('records the messages and readies the conversation once for the agent', async () => {
    useTestEnv({ queue: true });
    const app = await createApp();
    await app.init();
    await app.getHttpAdapter().getInstance().ready();
    const db = app.get(DatabaseService).db;
    const shop = await createShop(db);
    const phoneNumberId = `sim-e2e-${Date.now()}`;
    await db.insertInto('whatsapp_channels').values({ shop_id: shop.shopId, phone_number_id: phoneNumberId }).execute();
    try {
      const ctx = { phoneNumberId, from: '212699999999', profileName: 'Lina' };
      for (const body of ['Salam', 'Bghit nchri', 'Bague Soleil']) {
        const { body: payload, signature } = meta.sign(meta.text(ctx, body), TEST_APP_SECRET);
        await app.inject({ method: 'POST', url: '/webhooks/whatsapp', headers: { 'content-type': 'application/json', 'x-hub-signature-256': signature }, payload });
        await wait(200);
      }
      const ready = async () => {
        const rows = await db.selectFrom('domain_events').select('type').where('shop_id', '=', shop.shopId).execute();
        return rows;
      };
      const start = Date.now();
      while (!(await ready()).some((e) => e.type === 'ConversationReadyForAgent')) {
        if (Date.now() - start > 20_000) throw new Error('the conversation was never readied');
        await wait(300);
      }
      await wait(2500);
      const types = (await ready()).map((e) => e.type);
      expect(types.filter((t) => t === 'MessageReceived')).toHaveLength(3);
      expect(types.filter((t) => t === 'ConversationReadyForAgent')).toHaveLength(1);
      const delivered = await db.selectFrom('domain_events').select('delivered_at').where('shop_id', '=', shop.shopId).execute();
      expect(delivered.every((e) => e.delivered_at !== null)).toBe(true);
    } finally {
      await db.deleteFrom('whatsapp_webhook_events').where('shop_id', '=', shop.shopId).execute();
      await shop.cleanup();
      await app.close();
    }
  }, 60_000);
});
