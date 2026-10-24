import { createClient } from '@supabase/supabase-js';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { randomUUID } from 'node:crypto';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { DatabaseService } from '../src/database/database.service.js';
import { SendMessageFailedHandler, SendMessageHandler } from '../src/modules/outbound/send-message.handler.js';
import { startFakeGraph, type FakeGraph } from './fake-meta/graph-server.js';
import { useTestEnv } from './support/env.js';
import * as meta from './fake-meta/payloads.js';
import { TEST_APP_SECRET } from './support/env.js';
import { createShop } from './support/fixtures.js';
import { localSupabase } from './support/supabase.js';

const wait = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));
async function until<T>(read: () => Promise<T | undefined | null | false>, timeoutMs = 20_000): Promise<T> {
  const start = Date.now();
  for (;;) {
    const value = await read();
    if (value) return value;
    if (Date.now() - start > timeoutMs) throw new Error('timed out');
    await wait(250);
  }
}

describe('routes of the app (local Supabase Auth, fake Graph API)', () => {
  let app: NestFastifyApplication;
  let db: DatabaseService['db'];
  let graph: FakeGraph;
  let shop: Awaited<ReturnType<typeof createShop>>;
  const supabase = localSupabase();
  const admin = createClient(supabase.url, supabase.secretKey, { auth: { persistSession: false } });
  const password = `Pw-${randomUUID()}`;
  const userIds: string[] = [];
  const tokens: Record<'owner' | 'agent' | 'outsider', string> = { owner: '', agent: '', outsider: '' };
  let conversationId: string;
  let waId: string;
  const phoneNumberId = `sim-out-${Date.now()}`;

  async function newUser(role: keyof typeof tokens, member?: 'owner' | 'agent'): Promise<void> {
    const email = `${role}-${randomUUID().slice(0, 8)}@test.local`;
    const created = await admin.auth.admin.createUser({ email, password, email_confirm: true });
    const id = created.data.user!.id;
    userIds.push(id);
    if (member) await db.insertInto('shop_members').values({ shop_id: shop.shopId, user_id: id, role: member }).execute();
    const signedIn = await createClient(supabase.url, supabase.publishableKey, { auth: { persistSession: false } }).auth.signInWithPassword({ email, password });
    tokens[role] = signedIn.data.session!.access_token;
  }

  beforeAll(async () => {
    useTestEnv({ queue: true });
    graph = await startFakeGraph('graph-token');
    Object.assign(process.env, {
      WHATSAPP_ACCESS_TOKEN: 'graph-token',
      WHATSAPP_GRAPH_BASE_URL: graph.baseUrl,
      SUPABASE_URL: supabase.url,
      SUPABASE_SECRET_KEY: supabase.secretKey,
    });
    app = await createApp();
    await app.init();
    await app.getHttpAdapter().getInstance().ready();
    db = app.get(DatabaseService).db;
    shop = await createShop(db);
    await db.insertInto('whatsapp_channels').values({ shop_id: shop.shopId, phone_number_id: phoneNumberId }).execute();
    await newUser('owner', 'owner');
    await newUser('agent', 'agent');
    await newUser('outsider');
    const customer = await db.selectFrom('customers').select(['id', 'wa_id']).where('id', '=', shop.customerId).executeTakeFirstOrThrow();
    waId = customer.wa_id!;
    const conversation = await db
      .insertInto('conversations')
      .values({ shop_id: shop.shopId, customer_id: customer.id, last_customer_message_at: new Date() })
      .returning('id')
      .executeTakeFirstOrThrow();
    conversationId = conversation.id;
  }, 60_000);

  afterAll(async () => {
    await shop.cleanup();
    for (const id of userIds) await admin.auth.admin.deleteUser(id);
    await app.close();
    await graph.close();
  });

  const call = (method: 'POST', url: string, token: string | null, payload?: unknown) =>
    app.inject({ method, url, headers: { ...(token ? { authorization: `Bearer ${token}` } : {}), ...(payload !== undefined ? { 'content-type': 'application/json' } : {}) }, ...(payload !== undefined ? { payload: JSON.stringify(payload) } : {}) });
  const message = (id: string) => db.selectFrom('messages').selectAll().where('id', '=', id).executeTakeFirstOrThrow();

  describe('access', () => {
    it('refuses a call without a token or with a wrong one (401)', async () => {
      expect((await call('POST', `/conversations/${conversationId}/takeover`, null)).statusCode).toBe(401);
      expect((await call('POST', `/conversations/${conversationId}/takeover`, 'not-a-jwt')).statusCode).toBe(401);
    });

    it('refuses a user who is not a member of the shop (403), an unknown conversation (404), a bad id (400)', async () => {
      expect((await call('POST', `/conversations/${conversationId}/messages`, tokens.outsider, { type: 'text', text: 'Salam' })).statusCode).toBe(403);
      expect((await call('POST', `/conversations/${randomUUID()}/takeover`, tokens.owner)).statusCode).toBe(404);
      expect((await call('POST', '/conversations/abc/takeover', tokens.owner)).statusCode).toBe(400);
    });

    it('refuses a bad body (400) and sends nothing', async () => {
      const before = graph.sent.length;
      expect((await call('POST', `/conversations/${conversationId}/messages`, tokens.owner, { type: 'text', text: '   ' })).statusCode).toBe(400);
      expect((await call('POST', `/conversations/${conversationId}/messages`, tokens.owner, { type: 'audio' })).statusCode).toBe(400);
      expect(graph.sent.length).toBe(before);
    });
  });

  describe('sending', () => {
    it('stores the seller\'s message as pending, then sends it and records its wamid', async () => {
      const response = await call('POST', `/conversations/${conversationId}/messages`, tokens.owner, { type: 'text', text: 'Oui, c\'est offert.' });
      expect(response.statusCode).toBe(202);
      const { id } = response.json() as { id: string };
      const stored = await message(id);
      expect(stored).toMatchObject({ sender: 'seller', kind: 'text', body: 'Oui, c\'est offert.', is_template: false });
      const sent = await until(async () => {
        const row = await message(id);
        return row.wa_message_id ? row : null;
      });
      expect(sent.status).toBe('sent');
      expect(graph.sent.at(-1)).toMatchObject({ wamid: sent.wa_message_id, body: { to: waId, type: 'text', text: { body: 'Oui, c\'est offert.' } } });
    });

    it('then follows the statuses Meta sends back, with the real cost', async () => {
      const { id } = (await call('POST', `/conversations/${conversationId}/messages`, tokens.owner, { type: 'text', text: 'Un message suivi' })).json() as { id: string };
      const { wa_message_id: wamid } = await until(async () => {
        const row = await message(id);
        return row.wa_message_id ? row : null;
      });
      const ctx = { phoneNumberId, from: waId };
      for (const payload of [meta.status(ctx, wamid!, 'sent', { billable: true, category: 'utility' }), meta.status(ctx, wamid!, 'delivered'), meta.status(ctx, wamid!, 'read')]) {
        const { body, signature } = meta.sign(payload, TEST_APP_SECRET);
        const response = await app.inject({ method: 'POST', url: '/webhooks/whatsapp', headers: { 'content-type': 'application/json', 'x-hub-signature-256': signature }, payload: body });
        expect(response.statusCode).toBe(200);
      }
      const final = await until(async () => {
        const row = await message(id);
        return row.status === 'read' ? row : null;
      });
      expect(final).toMatchObject({ billable: true, pricing_category: 'utility', cost_dh: '0.10000' });
    });

    it('lets an agent member answer too', async () => {
      expect((await call('POST', `/conversations/${conversationId}/messages`, tokens.agent, { type: 'text', text: 'Bonjour' })).statusCode).toBe(202);
    });

    it('refuses free text outside the 24-hour window, accepts a template', async () => {
      await db.updateTable('conversations').set({ last_customer_message_at: new Date(Date.now() - 25 * 3600_000) }).where('id', '=', conversationId).execute();
      const refused = await call('POST', `/conversations/${conversationId}/messages`, tokens.owner, { type: 'text', text: 'Toujours là ?' });
      expect(refused.statusCode).toBe(422);
      expect(refused.json()).toMatchObject({ message: expect.stringContaining('24-hour') });

      const accepted = await call('POST', `/conversations/${conversationId}/messages`, tokens.owner, { type: 'template', name: 'order_confirmation', language: 'fr', text: 'Votre commande est confirmée.' });
      expect(accepted.statusCode).toBe(202);
      const id = (accepted.json() as { id: string }).id;
      await until(async () => (await message(id)).wa_message_id);
      expect(graph.sent.at(-1)?.body).toMatchObject({ type: 'template', template: { name: 'order_confirmation', language: { code: 'fr' } } });
      expect(await message(id)).toMatchObject({ is_template: true, body: 'Votre commande est confirmée.' });
      await db.updateTable('conversations').set({ last_customer_message_at: new Date() }).where('id', '=', conversationId).execute();
    });

    it('marks the message failed when WhatsApp refuses it, without retrying', async () => {
      graph.failSends(1, 400, 'Recipient phone number not in allowed list');
      const { id } = (await call('POST', `/conversations/${conversationId}/messages`, tokens.owner, { type: 'text', text: 'Refusé' })).json() as { id: string };
      const failed = await until(async () => {
        const row = await message(id);
        return row.status === 'failed' ? row : null;
      });
      expect(failed.wa_message_id).toBeNull();
      expect(failed.payload).toMatchObject({ send_error: expect.stringContaining('not in allowed list') });
    });

    it('sends from the number of the conversation when the shop has two active numbers', async () => {
      const handler = app.get(SendMessageHandler);
      const secondNumber = `second-${Date.now()}`;
      const channel = await db.insertInto('whatsapp_channels').values({ shop_id: shop.shopId, phone_number_id: secondNumber }).returning('id').executeTakeFirstOrThrow();
      const customer = await db
        .insertInto('customers')
        .values({ shop_id: shop.shopId, wa_id: `2126${Date.now()}`.slice(0, 12), name: 'Deuxième', avatar_hue: 1 })
        .returning('id')
        .executeTakeFirstOrThrow();
      const conversation = await db.insertInto('conversations').values({ shop_id: shop.shopId, customer_id: customer.id, channel_id: channel.id }).returning('id').executeTakeFirstOrThrow();
      const send = async (conversation_id: string, body: string) => {
        const row = await db.insertInto('messages').values({ shop_id: shop.shopId, conversation_id, kind: 'text', sender: 'seller', body }).returning('id').executeTakeFirstOrThrow();
        await handler.handle({ messageId: row.id });
        expect((await message(row.id)).status).toBe('sent');
      };
      await send(conversation.id, 'Par le deuxième numéro');
      expect(graph.sent.find((s) => s.body.text?.body === 'Par le deuxième numéro')?.phoneNumberId).toBe(secondNumber);

      // A conversation without a number (never reached by a webhook) uses the first active number of the shop.
      await send(conversationId, 'Par le numéro par défaut');
      expect(graph.sent.find((s) => s.body.text?.body === 'Par le numéro par défaut')?.phoneNumberId).toBe(phoneNumberId);

      // A conversation whose number was turned off is not sent from another number.
      await db.updateTable('whatsapp_channels').set({ active: false }).where('id', '=', channel.id).execute();
      const row = await db.insertInto('messages').values({ shop_id: shop.shopId, conversation_id: conversation.id, kind: 'text', sender: 'seller', body: 'Numéro éteint' }).returning('id').executeTakeFirstOrThrow();
      await handler.handle({ messageId: row.id });
      expect(await message(row.id)).toMatchObject({ status: 'failed', wa_message_id: null });
      expect(graph.sent.some((s) => s.body.text?.body === 'Numéro éteint')).toBe(false);
    });

    it('retries a server error, and marks the message failed when the retries are over', async () => {
      const handler = app.get(SendMessageHandler);
      const failedHandler = app.get(SendMessageFailedHandler);
      const row = await db
        .insertInto('messages')
        .values({ shop_id: shop.shopId, conversation_id: conversationId, kind: 'text', sender: 'seller', body: 'Retry' })
        .returning('id')
        .executeTakeFirstOrThrow();
      graph.failSends(1, 500);
      await expect(handler.handle({ messageId: row.id })).rejects.toThrow(/500/);
      expect((await message(row.id)).status).toBeNull();
      await handler.handle({ messageId: row.id });
      expect((await message(row.id)).status).toBe('sent');
      await handler.handle({ messageId: row.id }); // replay: not sent twice
      expect(graph.sent.filter((s) => s.body.text?.body === 'Retry')).toHaveLength(1);

      const lost = await db
        .insertInto('messages')
        .values({ shop_id: shop.shopId, conversation_id: conversationId, kind: 'text', sender: 'seller', body: 'Perdu' })
        .returning('id')
        .executeTakeFirstOrThrow();
      await failedHandler.handle({ messageId: lost.id });
      expect(await message(lost.id)).toMatchObject({ status: 'failed' });
    });
  });

  describe('taking over a conversation', () => {
    it('takes over and hands back, each time with a line in the conversation, and does nothing twice', async () => {
      const lines = async () =>
        (await db.selectFrom('messages').select('system_event').where('conversation_id', '=', conversationId).where('kind', '=', 'system').orderBy('seq').execute()).map((m) => m.system_event);
      expect((await call('POST', `/conversations/${conversationId}/takeover`, tokens.owner)).json()).toEqual({ mode: 'seller' });
      expect((await call('POST', `/conversations/${conversationId}/takeover`, tokens.owner)).json()).toEqual({ mode: 'seller' });
      expect(await lines()).toEqual(['taken_over']);
      expect((await call('POST', `/conversations/${conversationId}/handback`, tokens.owner)).json()).toEqual({ mode: 'ai' });
      expect(await lines()).toEqual(['taken_over', 'handed_back']);
      const events = await db.selectFrom('domain_events').select('type').where('subject_id', '=', conversationId).where('type', 'like', 'Conversation%').orderBy('seq').execute();
      expect(events.map((e) => e.type).filter((t) => t !== 'ConversationReadyForAgent')).toEqual(['ConversationTakenOver', 'ConversationHandedBack']);
    });
  });

  describe('the demo account', () => {
    it('signs in as the seller of the demo shop: allowed there (a forbidden change is refused by the rules), refused elsewhere', async () => {
      const signedIn = await createClient(supabase.url, supabase.publishableKey, { auth: { persistSession: false } }).auth.signInWithPassword({ email: 'salma@boutique.ma', password: 'motdepasse' });
      const token = signedIn.data.session!.access_token;
      const paid = await db.selectFrom('orders').select('id').where('status', '=', 'paid').limit(1).executeTakeFirstOrThrow();
      expect((await call('POST', `/orders/${paid.id}/status`, token, { to: 'new' })).statusCode).toBe(422);
      expect((await call('POST', `/conversations/${conversationId}/takeover`, token)).statusCode).toBe(403);
    });
  });

  describe('order status', () => {
    it('changes the status through the state machine, for an owner', async () => {
      const orderId = await shop.order('to_validate');
      const ok = await call('POST', `/orders/${orderId}/status`, tokens.owner, { to: 'confirmed', expectedVersion: 1 });
      expect(ok.statusCode).toBe(200);
      expect(ok.json()).toMatchObject({ status: 'confirmed', version: 2 });
    });

    it('refuses a forbidden change (422) and an old version (409)', async () => {
      const orderId = await shop.order('new');
      const forbidden = await call('POST', `/orders/${orderId}/status`, tokens.owner, { to: 'shipped' });
      expect(forbidden.statusCode).toBe(422);
      expect(forbidden.json()).toMatchObject({ message: 'an order cannot go from new to shipped' });
      expect((await call('POST', `/orders/${orderId}/status`, tokens.owner, { to: 'to_validate', expectedVersion: 5 })).statusCode).toBe(409);
      expect((await call('POST', `/orders/${orderId}/status`, tokens.owner, { to: 'flying' })).statusCode).toBe(400);
    });

    it('refuses an agent member (403), an outsider (403), no token (401), an unknown order (404)', async () => {
      const orderId = await shop.order('to_validate');
      expect((await call('POST', `/orders/${orderId}/status`, tokens.agent, { to: 'confirmed' })).statusCode).toBe(403);
      expect((await call('POST', `/orders/${orderId}/status`, tokens.outsider, { to: 'confirmed' })).statusCode).toBe(403);
      expect((await call('POST', `/orders/${orderId}/status`, null, { to: 'confirmed' })).statusCode).toBe(401);
      expect((await call('POST', `/orders/${randomUUID()}/status`, tokens.owner, { to: 'confirmed' })).statusCode).toBe(404);
      expect((await db.selectFrom('orders').select('status').where('id', '=', orderId).executeTakeFirstOrThrow()).status).toBe('to_validate');
    });
  });
});
