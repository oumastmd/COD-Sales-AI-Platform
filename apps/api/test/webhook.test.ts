import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { DatabaseService } from '../src/database/database.service.js';
import * as meta from './fake-meta/payloads.js';
import { createShop } from './support/fixtures.js';
import { TEST_APP_SECRET, TEST_VERIFY_TOKEN, useTestEnv } from './support/env.js';

describe('WhatsApp webhook (simulator, local database)', () => {
  let app: NestFastifyApplication;
  let db: DatabaseService['db'];
  let shop: Awaited<ReturnType<typeof createShop>>;
  const phoneNumberId = `sim-${Date.now()}`;
  const ctx = { phoneNumberId, from: '212612345678' };

  beforeAll(async () => {
    useTestEnv();
    app = await createApp();
    await app.init();
    await app.getHttpAdapter().getInstance().ready();
    db = app.get(DatabaseService).db;
    shop = await createShop(db);
    await db.insertInto('whatsapp_channels').values({ shop_id: shop.shopId, phone_number_id: phoneNumberId }).execute();
  });
  afterAll(async () => {
    await db.deleteFrom('whatsapp_webhook_events').where('shop_id', '=', shop.shopId).execute();
    await shop.cleanup();
    await app.close();
  });

  const post = (payload: unknown, options: { secret?: string; signature?: string | null } = {}) => {
    const { body, signature } = meta.sign(payload, options.secret ?? TEST_APP_SECRET);
    const headers: Record<string, string> = { 'content-type': 'application/json' };
    if (options.signature !== null) headers['x-hub-signature-256'] = options.signature ?? signature;
    return app.inject({ method: 'POST', url: '/webhooks/whatsapp', headers, payload: body });
  };
  const stored = () => db.selectFrom('whatsapp_webhook_events').selectAll().where('shop_id', '=', shop.shopId).orderBy('received_at').execute();

  it('answers Meta\'s subscription check with the challenge', async () => {
    const url = `/webhooks/whatsapp?hub.mode=subscribe&hub.verify_token=${TEST_VERIFY_TOKEN}&hub.challenge=12345`;
    const ok = await app.inject({ method: 'GET', url });
    expect(ok.statusCode).toBe(200);
    expect(ok.body).toBe('12345');
    const bad = await app.inject({ method: 'GET', url: url.replace(TEST_VERIFY_TOKEN, 'wrong') });
    expect(bad.statusCode).toBe(401);
    const noMode = await app.inject({ method: 'GET', url: `/webhooks/whatsapp?hub.verify_token=${TEST_VERIFY_TOKEN}&hub.challenge=1` });
    expect(noMode.statusCode).toBe(401);
  });

  it('accepts a signed webhook quickly and keeps it as received', async () => {
    const payload = meta.text(ctx, 'Salam, bch7al hadi ?');
    const started = performance.now();
    const response = await post(payload);
    const elapsed = performance.now() - started;
    expect(response.statusCode).toBe(200);
    expect(elapsed).toBeLessThan(100);
    const rows = await stored();
    expect(rows).toHaveLength(1);
    expect(rows[0]).toMatchObject({ signature_valid: true, event_type: 'messages', processed_at: null });
    expect(rows[0]?.payload).toEqual(payload);
  });

  it('refuses a bad, missing or malformed signature and stores nothing', async () => {
    const before = (await stored()).length;
    expect((await post(meta.text(ctx, 'x'), { secret: 'other-secret' })).statusCode).toBe(401);
    expect((await post(meta.text(ctx, 'x'), { signature: null })).statusCode).toBe(401);
    expect((await post(meta.text(ctx, 'x'), { signature: 'sha256=abc' })).statusCode).toBe(401);
    expect((await stored()).length).toBe(before);
  });

  it('keeps the webhook of an unknown number, marks it ignored', async () => {
    const response = await post(meta.text({ ...ctx, phoneNumberId: 'unknown-number' }, 'Salam'));
    expect(response.statusCode).toBe(200);
    const rows = await db.selectFrom('whatsapp_webhook_events').selectAll().where('shop_id', 'is', null).orderBy('received_at', 'desc').limit(1).execute();
    expect(rows[0]).toMatchObject({ shop_id: null, signature_valid: true });
    expect(rows[0]?.processed_at).not.toBeNull();
    await db.deleteFrom('whatsapp_webhook_events').where('id', '=', rows[0]!.id).execute();
  });

  it('keeps a signed payload of an unexpected shape without processing it', async () => {
    const response = await post({ hello: 'world' });
    expect(response.statusCode).toBe(200);
    const rows = await db.selectFrom('whatsapp_webhook_events').selectAll().where('event_type', '=', 'unexpected').orderBy('received_at', 'desc').limit(1).execute();
    expect(rows[0]?.processed_at).not.toBeNull();
    await db.deleteFrom('whatsapp_webhook_events').where('id', '=', rows[0]!.id).execute();
  });

  it('builds every kind of webhook the simulator offers', async () => {
    for (const payload of [meta.voice(ctx), meta.image(ctx, 'Photo'), meta.video(ctx), meta.location(ctx), meta.adReply(ctx, 'ad-1'), meta.status(ctx, 'wamid.X', 'sent', { billable: true, category: 'marketing' })]) {
      expect((await post(payload)).statusCode).toBe(200);
    }
    expect((await stored()).length).toBeGreaterThanOrEqual(7);
  });
});
