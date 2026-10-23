import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { randomUUID } from 'node:crypto';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { DatabaseService } from '../src/database/database.service.js';
import { UnknownMessageError } from '../src/modules/whatsapp/message-status.service.js';
import { ProcessWebhookHandler } from '../src/modules/whatsapp/process-webhook.handler.js';
import * as meta from './fake-meta/payloads.js';
import { TEST_APP_SECRET, useTestEnv } from './support/env.js';
import { createShop } from './support/fixtures.js';

describe('delivery statuses and cost (simulator, local database)', () => {
  let app: NestFastifyApplication;
  let db: DatabaseService['db'];
  let shop: Awaited<ReturnType<typeof createShop>>;
  let handler: ProcessWebhookHandler;
  let conversationId: string;
  const phoneNumberId = `sim-st-${Date.now()}`;
  const ctx = { phoneNumberId, from: '212611223344' };

  beforeAll(async () => {
    useTestEnv();
    app = await createApp();
    await app.init();
    await app.getHttpAdapter().getInstance().ready();
    db = app.get(DatabaseService).db;
    handler = app.get(ProcessWebhookHandler);
    shop = await createShop(db);
    await db.insertInto('whatsapp_channels').values({ shop_id: shop.shopId, phone_number_id: phoneNumberId }).execute();
    const conversation = await db.insertInto('conversations').values({ shop_id: shop.shopId, customer_id: shop.customerId }).returning('id').executeTakeFirstOrThrow();
    conversationId = conversation.id;
  });
  afterAll(async () => {
    await db.deleteFrom('whatsapp_webhook_events').where('shop_id', '=', shop.shopId).execute();
    await shop.cleanup();
    await app.close();
  });

  /** A message the shop sent, already known by its wamid (as after the send job). */
  async function sentMessage(): Promise<{ id: string; wamid: string }> {
    const wamid = `wamid.ST${randomUUID()}`;
    const row = await db
      .insertInto('messages')
      .values({ shop_id: shop.shopId, conversation_id: conversationId, kind: 'text', sender: 'seller', body: 'Bonjour', wa_message_id: wamid })
      .returning('id')
      .executeTakeFirstOrThrow();
    return { id: row.id, wamid };
  }
  /** Receives a signed status webhook and processes it as the job would. */
  async function deliver(payload: unknown): Promise<string> {
    const { body, signature } = meta.sign(payload, TEST_APP_SECRET);
    await app.inject({ method: 'POST', url: '/webhooks/whatsapp', headers: { 'content-type': 'application/json', 'x-hub-signature-256': signature }, payload: body });
    const event = await db.selectFrom('whatsapp_webhook_events').select('id').where('shop_id', '=', shop.shopId).orderBy('received_at', 'desc').limit(1).executeTakeFirstOrThrow();
    await handler.handle({ eventId: event.id });
    return event.id;
  }
  const load = (id: string) => db.selectFrom('messages').selectAll().where('id', '=', id).executeTakeFirstOrThrow();
  const conversation = () => db.selectFrom('conversations').select('cost_dh').where('id', '=', conversationId).executeTakeFirstOrThrow();
  const today = () => db.selectFrom('daily_stats').selectAll().where('shop_id', '=', shop.shopId).executeTakeFirst();

  it('follows sent → delivered → read, whatever the order they arrive in', async () => {
    const { id, wamid } = await sentMessage();
    await deliver(meta.status(ctx, wamid, 'read'));
    expect((await load(id)).status).toBe('read');
    await deliver(meta.status(ctx, wamid, 'delivered'));
    await deliver(meta.status(ctx, wamid, 'sent'));
    expect((await load(id)).status).toBe('read');
  });

  it('moves a message through the three statuses', async () => {
    const { id, wamid } = await sentMessage();
    for (const state of ['sent', 'delivered', 'read'] as const) {
      await deliver(meta.status(ctx, wamid, state));
      expect((await load(id)).status).toBe(state);
    }
  });

  it('records a paying message\'s cost once, in the message, the conversation and the day', async () => {
    const { id, wamid } = await sentMessage();
    const webhook = meta.status(ctx, wamid, 'sent', { billable: true, category: 'marketing' });
    await deliver(webhook);
    expect(await load(id)).toMatchObject({ status: 'sent', billable: true, pricing_category: 'marketing', cost_dh: '0.50000' });
    expect(Number((await conversation()).cost_dh)).toBe(0.5);
    expect(Number((await today())?.whatsapp_cost_dh)).toBe(0.5);
    // Meta sends the webhook again, and the pricing comes back on later statuses: nothing is counted twice.
    await deliver(webhook);
    await deliver(meta.status(ctx, wamid, 'delivered', { billable: true, category: 'marketing' }));
    expect(Number((await conversation()).cost_dh)).toBe(0.5);
    expect(Number((await today())?.whatsapp_cost_dh)).toBe(0.5);
  });

  it('counts a free message as 0 and gives the share of free messages of the day', async () => {
    const { id, wamid } = await sentMessage();
    await deliver(meta.status(ctx, wamid, 'sent', { billable: false, category: 'service' }));
    expect(await load(id)).toMatchObject({ billable: false, pricing_category: 'service' });
    expect(Number((await load(id)).cost_dh)).toBe(0);
    expect(Number((await conversation()).cost_dh)).toBe(0.5);
    const day = await today();
    const stats = await db.selectFrom('messages').select(['billable']).where('conversation_id', '=', conversationId).where('billable', 'is not', null).execute();
    expect(day?.free_percent).toBe(Math.round((100 * stats.filter((m) => m.billable === false).length) / stats.length));
  });

  it('does not invent a cost when the price of the category is unknown', async () => {
    const { id, wamid } = await sentMessage();
    await deliver(meta.status(ctx, wamid, 'sent', { billable: true, category: 'authentication' }));
    expect(await load(id)).toMatchObject({ billable: true, pricing_category: 'authentication', cost_dh: null });
  });

  it('marks a refused message failed with the reason, but not one already delivered', async () => {
    const refused = await sentMessage();
    await deliver(meta.status(ctx, refused.wamid, 'sent'));
    await deliver(meta.status(ctx, refused.wamid, 'failed', { errorCode: 131026 }));
    expect(await load(refused.id)).toMatchObject({ status: 'failed', payload: { send_error: 'Re-engagement message', send_error_code: 131026 } });

    const fine = await sentMessage();
    await deliver(meta.status(ctx, fine.wamid, 'delivered'));
    await deliver(meta.status(ctx, fine.wamid, 'failed'));
    expect((await load(fine.id)).status).toBe('delivered');
  });

  it('waits for a message it does not know yet (retry), then lets an old status go', async () => {
    const wamid = `wamid.NEVER${randomUUID()}`;
    const { body, signature } = meta.sign(meta.status(ctx, wamid, 'delivered'), TEST_APP_SECRET);
    await app.inject({ method: 'POST', url: '/webhooks/whatsapp', headers: { 'content-type': 'application/json', 'x-hub-signature-256': signature }, payload: body });
    const event = await db.selectFrom('whatsapp_webhook_events').select('id').where('shop_id', '=', shop.shopId).orderBy('received_at', 'desc').limit(1).executeTakeFirstOrThrow();
    await expect(handler.handle({ eventId: event.id })).rejects.toBeInstanceOf(UnknownMessageError);
    expect((await db.selectFrom('whatsapp_webhook_events').select('processed_at').where('id', '=', event.id).executeTakeFirstOrThrow()).processed_at).toBeNull();
    await db.updateTable('whatsapp_webhook_events').set({ received_at: new Date(Date.now() - 10 * 60_000) }).where('id', '=', event.id).execute();
    await handler.handle({ eventId: event.id });
    expect((await db.selectFrom('whatsapp_webhook_events').select('processed_at').where('id', '=', event.id).executeTakeFirstOrThrow()).processed_at).not.toBeNull();
  });
});
