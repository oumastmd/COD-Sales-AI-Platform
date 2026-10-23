import { createClient } from '@supabase/supabase-js';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { DatabaseService } from '../src/database/database.service.js';
import * as meta from './fake-meta/payloads.js';
import { startFakeGraph } from './fake-meta/graph-server.js';
import { TEST_APP_SECRET, useTestEnv } from './support/env.js';
import { createShop } from './support/fixtures.js';
import { localSupabase } from './support/supabase.js';

describe('media through the queue (end to end)', () => {
  it('a voice note sent to the webhook ends up in chat-media', async () => {
    useTestEnv({ queue: true });
    const graph = await startFakeGraph('t');
    process.env.WHATSAPP_ACCESS_TOKEN = 't';
    process.env.WHATSAPP_GRAPH_BASE_URL = graph.baseUrl;
    process.env.SUPABASE_URL = localSupabase().url;
    process.env.SUPABASE_SECRET_KEY = localSupabase().secretKey;
    const app = await createApp();
    await app.init();
    await app.getHttpAdapter().getInstance().ready();
    const db = app.get(DatabaseService).db;
    const shop = await createShop(db);
    const phoneNumberId = `sim-mq-${Date.now()}`;
    await db.insertInto('whatsapp_channels').values({ shop_id: shop.shopId, phone_number_id: phoneNumberId }).execute();
    try {
      const { body, signature } = meta.sign(meta.voice({ phoneNumberId, from: '212600001234' }, 'media-v-queue'), TEST_APP_SECRET);
      await app.inject({ method: 'POST', url: '/webhooks/whatsapp', headers: { 'content-type': 'application/json', 'x-hub-signature-256': signature }, payload: body });
      const start = Date.now();
      let path: string | null = null;
      while (!path) {
        if (Date.now() - start > 25_000) throw new Error('the voice note was never stored');
        await new Promise((resolve) => setTimeout(resolve, 300));
        path = (await db.selectFrom('messages').select('media_path').where('shop_id', '=', shop.shopId).executeTakeFirst())?.media_path ?? null;
      }
      expect(path).toMatch(new RegExp(`^${shop.shopId}/[0-9a-f-]{36}/[0-9a-f-]{36}\\.ogg$`));
      await createClient(localSupabase().url, localSupabase().secretKey, { auth: { persistSession: false } }).storage.from('chat-media').remove([path]);
    } finally {
      await db.deleteFrom('whatsapp_webhook_events').where('shop_id', '=', shop.shopId).execute();
      await shop.cleanup();
      await app.close();
      await graph.close();
    }
  }, 60_000);
});
