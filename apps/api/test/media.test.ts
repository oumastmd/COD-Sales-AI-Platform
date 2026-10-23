import { createClient } from '@supabase/supabase-js';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { DatabaseService } from '../src/database/database.service.js';
import { DownloadMediaFailedHandler, DownloadMediaHandler } from '../src/modules/whatsapp/download-media.handler.js';
import { GraphClient } from '../src/modules/whatsapp/graph-client.js';
import { ProcessWebhookHandler } from '../src/modules/whatsapp/process-webhook.handler.js';
import * as meta from './fake-meta/payloads.js';
import { startFakeGraph, type FakeGraph } from './fake-meta/graph-server.js';
import { TEST_APP_SECRET, useTestEnv } from './support/env.js';
import { createShop } from './support/fixtures.js';
import { localSupabase } from './support/supabase.js';

const TOKEN = 'test-graph-token';

describe('inbound media (fake Graph API, local Storage)', () => {
  let app: NestFastifyApplication;
  let db: DatabaseService['db'];
  let graph: FakeGraph;
  let shop: Awaited<ReturnType<typeof createShop>>;
  let processWebhook: ProcessWebhookHandler;
  let download: DownloadMediaHandler;
  const phoneNumberId = `sim-media-${Date.now()}`;
  const storage = () => createClient(localSupabase().url, localSupabase().secretKey, { auth: { persistSession: false } }).storage.from('chat-media');

  beforeAll(async () => {
    useTestEnv();
    graph = await startFakeGraph(TOKEN);
    process.env.WHATSAPP_ACCESS_TOKEN = TOKEN;
    process.env.WHATSAPP_GRAPH_BASE_URL = graph.baseUrl;
    process.env.SUPABASE_URL = localSupabase().url;
    process.env.SUPABASE_SECRET_KEY = localSupabase().secretKey;
    app = await createApp();
    await app.init();
    await app.getHttpAdapter().getInstance().ready();
    db = app.get(DatabaseService).db;
    processWebhook = app.get(ProcessWebhookHandler);
    download = app.get(DownloadMediaHandler);
    shop = await createShop(db);
    await db.insertInto('whatsapp_channels').values({ shop_id: shop.shopId, phone_number_id: phoneNumberId }).execute();
  });
  afterAll(async () => {
    const paths = await db.selectFrom('messages').select('media_path').where('shop_id', '=', shop.shopId).where('media_path', 'is not', null).execute();
    if (paths.length) await storage().remove(paths.map((p) => p.media_path!));
    await db.deleteFrom('whatsapp_webhook_events').where('shop_id', '=', shop.shopId).execute();
    await shop.cleanup();
    await app.close();
    await graph.close();
  });

  let sender = 0;
  /** Receives a webhook for a new customer and returns her stored message. */
  async function receive(build: (ctx: meta.SimContext) => unknown) {
    const ctx = { phoneNumberId, from: `21670000${String(++sender).padStart(4, '0')}`, profileName: 'Cliente' };
    const { body, signature } = meta.sign(build(ctx), TEST_APP_SECRET);
    await app.inject({ method: 'POST', url: '/webhooks/whatsapp', headers: { 'content-type': 'application/json', 'x-hub-signature-256': signature }, payload: body });
    const event = await db.selectFrom('whatsapp_webhook_events').select('id').where('shop_id', '=', shop.shopId).orderBy('received_at', 'desc').limit(1).executeTakeFirstOrThrow();
    await processWebhook.handle({ eventId: event.id });
    const customer = await db.selectFrom('customers').select('id').where('shop_id', '=', shop.shopId).where('wa_id', '=', ctx.from).executeTakeFirstOrThrow();
    return db
      .selectFrom('messages')
      .innerJoin('conversations', 'conversations.id', 'messages.conversation_id')
      .selectAll('messages')
      .where('conversations.customer_id', '=', customer.id)
      .executeTakeFirstOrThrow();
  }
  const reload = (id: string) => db.selectFrom('messages').selectAll().where('id', '=', id).executeTakeFirstOrThrow();

  it('stores a voice note and a photo in chat-media, at the path of the message', async () => {
    for (const [build, extension, type] of [
      [(c: meta.SimContext) => meta.voice(c, 'media-v-ok'), 'ogg', 'audio/ogg'],
      [(c: meta.SimContext) => meta.image(c, 'Ma bague', 'media-i-ok'), 'jpg', 'image/jpeg'],
      [(c: meta.SimContext) => meta.video(c, 'media-vid-ok'), 'mp4', 'video/mp4'],
    ] as const) {
      const message = await receive(build);
      await download.handle({ messageId: message.id });
      const stored = await reload(message.id);
      expect(stored.media_path).toBe(`${shop.shopId}/${message.conversation_id}/${message.id}.${extension}`);
      expect(stored.payload).not.toHaveProperty('media_error');
      const file = await storage().download(stored.media_path!);
      expect(file.error).toBeNull();
      expect(file.data?.type).toBe(type);
    }
  });

  it('does nothing the second time', async () => {
    const message = await receive((c) => meta.image(c, undefined, 'media-i-twice'));
    await download.handle({ messageId: message.id });
    const before = graph.requests.length;
    await download.handle({ messageId: message.id });
    expect(graph.requests.length).toBe(before);
  });

  it.each([
    ['expired media', 'media-gone-1', 'no longer exists'],
    ['a type the bucket refuses', 'media-exe-1', 'not accepted'],
    ['a file over the limit', 'media-huge-1', 'too large'],
  ])('keeps the message without a file and says why: %s', async (_name, mediaId, reason) => {
    const message = await receive((c) => meta.image(c, undefined, mediaId));
    await expect(download.handle({ messageId: message.id })).resolves.toBeUndefined();
    const stored = await reload(message.id);
    expect(stored.media_path).toBeNull();
    expect(stored.payload).toMatchObject({ media_error: expect.stringContaining(reason) });
  });

  it('retries a server error, then marks the message once the retries are over', async () => {
    const message = await receive((c) => meta.image(c, undefined, 'media-i-flaky'));
    graph.failNext('media-i-flaky', 1);
    await expect(download.handle({ messageId: message.id })).rejects.toThrow(/500/);
    expect((await reload(message.id)).payload).not.toHaveProperty('media_error');
    await download.handle({ messageId: message.id }); // the retry works
    expect((await reload(message.id)).media_path).not.toBeNull();

    const lost = await receive((c) => meta.image(c, undefined, 'media-i-lost'));
    await app.get(DownloadMediaFailedHandler).handle({ messageId: lost.id });
    expect((await reload(lost.id)).payload).toMatchObject({ media_error: expect.stringContaining('several attempts') });
  });

  it('refuses a download URL that is not Meta\'s', async () => {
    const client = app.get(GraphClient);
    await expect(client.download('https://evil.example.com/file', 1000)).rejects.toThrow(/not served by Meta/);
    await expect(client.download('http://169.254.169.254/latest', 1000)).rejects.toThrow(/not served by Meta/);
  });

  it('is private: the bucket answers nothing without a key', async () => {
    const message = await receive((c) => meta.image(c, undefined, 'media-i-private'));
    await download.handle({ messageId: message.id });
    const path = (await reload(message.id)).media_path!;
    const anonymous = await fetch(`${localSupabase().url}/storage/v1/object/public/chat-media/${path}`);
    expect(anonymous.ok).toBe(false);
  });

  it('shows the message first: the file comes afterwards', async () => {
    const message = await receive((c) => meta.voice(c, 'media-v-late'));
    expect(message.media_path).toBeNull();
  });
});
