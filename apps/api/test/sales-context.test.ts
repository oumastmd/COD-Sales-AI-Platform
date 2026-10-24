import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { localClock } from '../src/modules/sales-agent/context/clock.js';
import { SalesContextService } from '../src/modules/sales-agent/context/sales-context.service.js';
import { startBackend } from './support/app.js';

// The demo shop and Khadija's conversation (see supabase/seed.sql). Read only.
const DEMO_SHOP = '2a7580a3-8fcd-5cc1-8872-7365679750d3';
const KHADIJA = '6c181216-816b-5af8-a474-b54ff4f0efe7';
const NOON = new Date('2026-10-23T12:00:00Z');
const LOCAL = (at: Date) => localClock(at, 'Africa/Casablanca');
/** An instant at which the shop's local time is `time` on 23-24 October 2026 (the time zone rules are the database's, not ours). */
const instantAtLocal = (time: string): Date => [0, 1, 2].map((h) => new Date(Date.UTC(2026, 9, 23, Number(time.slice(0, 2)) - 1 + h, Number(time.slice(3)))))
  .find((at) => LOCAL(at).time === time)!;

describe('prompt context on the demo data', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let context: SalesContextService;
  const db = () => backend.database.db;
  beforeAll(async () => {
    backend = await startBackend();
    context = backend.get(SalesContextService);
  });
  afterAll(async () => backend.stop());

  it('puts the right data in the fixed part', async () => {
    const { system, promptVersion } = await context.build(db(), DEMO_SHOP, KHADIJA, { now: NOON });
    expect(promptVersion).toBe('v1.4');
    expect(system).toContain('Tu es l\'assistante de vente');
    expect(system).toContain('Parure Lune');
    expect(system).toContain('- Agadir : 19 DH · 24 h');
    expect(system).toContain('2 pièces = livraison gratuite');
    // Not running today: switched off (o3) or not started (o2).
    expect(system).not.toContain('Parure Lune à 179 DH');
    expect(system).not.toContain('La 2e pièce à −50 %');
    expect(system).toContain('Ce ne sont pas des bijoux en or massif');
    expect(system).toContain('RUPTURE');
  });

  it('puts Khadija\'s conversation in the variable part and the turns', async () => {
    const { messages, conversation } = await context.build(db(), DEMO_SHOP, KHADIJA, { now: NOON });
    const first = messages[0];
    expect(first?.role).toBe('user');
    expect(String(first?.content)).toContain('Khadija Elalami');
    expect(String(first?.content)).toContain(`Heure locale : ${LOCAL(NOON).label}`);
    expect(String(first?.content)).toContain('Hors horaires calmes');
    expect(conversation.sandbox).toBe(false);
    const turns = messages.slice(1);
    expect(turns.length).toBeLessThanOrEqual(10);
    expect(turns.some((m) => m.role === 'assistant')).toBe(true);
    expect(turns.at(-1)?.role).toBeDefined();
  });

  it('tells the agent when the shop is in quiet hours', async () => {
    const quiet = await context.build(db(), DEMO_SHOP, KHADIJA, { now: instantAtLocal('23:30') });
    expect(quiet.quietHours).toBe(true);
    expect(String(quiet.messages[0]?.content)).toContain('Horaires calmes EN COURS');
  });

  it('is byte for byte the same fixed part from one call to the next', async () => {
    const a = await context.build(db(), DEMO_SHOP, KHADIJA, { now: NOON });
    const b = await context.build(db(), DEMO_SHOP, KHADIJA, { now: new Date('2026-10-23T18:45:00Z'), findLearnedAnswers: async () => [{ id: 'x', question: 'q', answer: 'a', similarity: 0.9 }] });
    expect(b.system).toBe(a.system);
    expect(b.messages[0]?.content).not.toBe(a.messages[0]?.content);
  });
});

describe('prompt context: cache and history (throw-away shop)', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let context: SalesContextService;
  let conversationId: string;
  let variantId: string;
  const db = () => backend.database.db;
  const shopId = () => backend.shop.shopId;

  beforeAll(async () => {
    backend = await startBackend();
    context = backend.get(SalesContextService);
    const product = await db().insertInto('products').values({ shop_id: shopId(), name: 'Bague Test', category: 'ring', price_dh: '99', sort_order: 1 }).returning('id').executeTakeFirstOrThrow();
    const variant = await db().insertInto('variants').values({ shop_id: shopId(), product_id: product.id, metal: 'gold', size_label: '54', stock: 5 }).returning('id').executeTakeFirstOrThrow();
    variantId = variant.id;
    const conversation = await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow();
    conversationId = conversation.id;
  });
  afterAll(async () => backend.stop());
  beforeEach(async () => {
    await db().deleteFrom('messages').where('shop_id', '=', shopId()).execute();
  });

  let clock = Date.parse('2026-10-23T10:00:00Z');
  async function say(sender: 'customer' | 'ai' | 'seller', body: string): Promise<void> {
    await db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'text', sender, body, created_at: new Date((clock += 1000)) }).execute();
  }

  it('keeps the same bytes when the stock count changes, and changes them when a jewel runs out', async () => {
    const before = await context.build(db(), shopId(), conversationId, { now: NOON });
    expect(before.system).toContain('en stock');
    await db().updateTable('variants').set({ stock: 3 }).where('id', '=', variantId).execute();
    expect((await context.build(db(), shopId(), conversationId, { now: NOON })).system).toBe(before.system);
    await db().updateTable('variants').set({ stock: 0 }).where('id', '=', variantId).execute();
    const after = await context.build(db(), shopId(), conversationId, { now: NOON });
    expect(after.system).not.toBe(before.system);
    expect(after.system).toContain('RUPTURE');
    await db().updateTable('variants').set({ stock: 5 }).where('id', '=', variantId).execute();
  });

  it('sends the last 10 messages as turns, oldest first, the seller\'s words marked', async () => {
    for (let i = 1; i <= 8; i++) await say(i % 2 ? 'customer' : 'ai', `message ${i}`);
    await say('seller', 'je vous appelle');
    await say('customer', 'message 10');
    await say('customer', 'message 11');
    const { messages } = await context.build(db(), shopId(), conversationId, { now: NOON });
    const turns = messages.slice(1);
    expect(turns.map((m) => m.content)).toEqual(['message 2', 'message 3', 'message 4', 'message 5', 'message 6', 'message 7', 'message 8', '(écrit par la vendeuse) je vous appelle', 'message 10', 'message 11']);
    expect(turns.at(-1)?.role).toBe('user');
  });

  it('keeps the whole latest burst of the customer even beyond 10 messages', async () => {
    await say('ai', 'Bonjour');
    for (let i = 1; i <= 13; i++) await say('customer', `rafale ${i}`);
    const turns = (await context.build(db(), shopId(), conversationId, { now: NOON })).messages.slice(1);
    expect(turns).toHaveLength(13);
    expect(turns[0]?.content).toBe('rafale 1');
    expect(turns.at(-1)?.content).toBe('rafale 13');
  });

  it('gives a voice note by its transcript, and says when it is not transcribed', async () => {
    await db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'voice', sender: 'customer', transcript: 'bghit bague dyal dahab', created_at: new Date((clock += 1000)) }).execute();
    await db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'voice', sender: 'customer', created_at: new Date((clock += 1000)) }).execute();
    const turns = (await context.build(db(), shopId(), conversationId, { now: NOON })).messages.slice(1);
    expect(turns[0]?.content).toBe('[Vocal] bghit bague dyal dahab');
    expect(String(turns[1]?.content)).toContain('Vocal que tu n');
  });
});
