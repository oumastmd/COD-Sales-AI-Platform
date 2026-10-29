import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import type { Env } from '../src/config/env.js';
import { AiProvider } from '../src/modules/ai/ai-provider.js';
import { productRef } from '../src/modules/catalog/refs.js';
import { SalesAgentService } from '../src/modules/sales-agent/sales-agent.service.js';
import { GraphClient } from '../src/modules/whatsapp/graph-client.js';
import { startFakeGraph } from './fake-meta/graph-server.js';
import { startBackend } from './support/app.js';
import { FakeAiProvider } from './support/fake-ai.js';
import { addProduct } from './support/fixtures.js';

const NOON = new Date('2026-10-23T12:00:00Z');

describe('clickable menus in the conversation (fake model, local database)', () => {
  const fake = new FakeAiProvider();
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let agent: SalesAgentService;
  let conversationId: string;
  let productId: string;
  const db = () => backend.database.db;
  const shopId = () => backend.shop.shopId;

  beforeAll(async () => {
    backend = await startBackend({ overrides: [{ provide: AiProvider, useValue: fake }] });
    agent = backend.get(SalesAgentService);
    const product = await addProduct(db(), shopId(), { name: 'Bague Soleil', price_dh: '99', category: 'Bagues' });
    productId = product.id;
    await db().insertInto('variants').values({ shop_id: shopId(), product_id: product.id, option1: 'Doré', option2: '54', stock: 5 }).execute();
    await db().insertInto('cities').values({ shop_id: shopId(), name: 'Agadir', alt_names: ['agadir'], fee_dh: '19', delivery_hours: 24, sort_order: 1 }).execute();
    await db().updateTable('shop_settings').set({ quick_replies_enabled: true }).where('shop_id', '=', shopId()).execute();
  });
  afterAll(async () => {
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await backend.stop();
  });
  beforeEach(async () => {
    fake.replies = [];
    fake.calls = [];
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().updateTable('conversations').set({ active_order_id: null }).where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('orders').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    conversationId = (await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow()).id;
  });

  const say = (sender: 'customer' | 'ai', body: string, replyId?: string) =>
    db()
      .insertInto('messages')
      .values({ shop_id: shopId(), conversation_id: conversationId, kind: 'text', sender, body, ...(replyId ? { payload: JSON.stringify({ reply: { id: replyId, title: body } }) } : {}) })
      .execute();
  const aiMessages = () => db().selectFrom('messages').select(['kind', 'body', 'payload']).where('conversation_id', '=', conversationId).where('sender', '=', 'ai').orderBy('created_at').orderBy('seq').execute();

  it('sends the main menu under the first answer of a conversation, and not under the next ones', async () => {
    await say('customer', 'السلام عليكم');
    fake.replies.push({ text: 'وعليكم السلام ورحمة الله وبركاته، أهلا وسهلا بك.', usage: { input: 100, output: 10 } });
    await agent.runTurn(shopId(), conversationId, NOON);
    const first = await aiMessages();
    expect(first.map((m) => m.kind)).toEqual(['text', 'choices']);
    expect((first[1]!.payload as { choices: { items: { id: string }[] } }).choices.items.map((i) => i.id)).toEqual(['m:offers', 'm:cats', 'm:human']);

    await say('customer', 'كم سعر الخاتم؟');
    fake.replies.push({ text: 'سعر الخاتم 99 درهم.', usage: { input: 100, output: 10 } });
    await agent.runTurn(shopId(), conversationId, NOON);
    expect((await aiMessages()).map((m) => m.kind)).toEqual(['text', 'choices', 'text']);
  });

  it('answers a tap on « products » itself, with no call to the model: the categories, then the products', async () => {
    await say('ai', 'أهلا وسهلا بك.');
    await say('customer', 'المنتجات', 'm:cats');
    const outcome = await agent.runTurn(shopId(), conversationId, NOON);
    expect(outcome.status).toBe('replied');
    expect(fake.calls).toHaveLength(0);
    const [categories] = await aiMessages().then((m) => m.filter((x) => x.kind === 'choices'));
    expect((categories!.payload as { choices: { items: { title: string; id: string }[] } }).choices.items[0]).toMatchObject({ title: 'Bagues' });
    const run = await db().selectFrom('ai_runs').select(['model', 'cost_dh']).where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
    expect(run).toMatchObject({ model: 'menu' });
    expect(Number(run.cost_dh)).toBe(0);

    const categoryId = (categories!.payload as { choices: { items: { id: string }[] } }).choices.items[0]!.id;
    await say('customer', 'Bagues', categoryId);
    await agent.runTurn(shopId(), conversationId, NOON);
    const products = (await aiMessages()).filter((m) => m.kind === 'choices').at(-1)!;
    expect((products.payload as { choices: { items: { id: string; description: string }[] } }).choices.items[0]).toMatchObject({ id: `p:${productRef(productId)}`, description: '99 درهم' });

    await say('customer', 'Bague Soleil', `p:${productRef(productId)}`);
    await agent.runTurn(shopId(), conversationId, NOON);
    const card = (await aiMessages()).at(-1)!;
    expect(card.body).toContain('99 درهم');
    expect((card.payload as { choices: { items: { id: string }[] } }).choices.items[0]!.id).toBe(`o:${productRef(productId)}`);
    expect(fake.calls).toHaveLength(0);
  });

  it('gives « order now » to the agent, which reads what she tapped', async () => {
    await say('ai', 'Bague Soleil: 99 درهم.');
    await say('customer', 'اطلب الآن', `o:${productRef(productId)}`);
    fake.replies.push({ text: 'ممتاز، ما اسمك الكامل من فضلك؟', usage: { input: 100, output: 10 } });
    await agent.runTurn(shopId(), conversationId, NOON);
    expect(fake.calls).toHaveLength(1);
    expect(JSON.stringify(fake.calls[0])).toContain(`[bouton choisi : o:${productRef(productId)}]`);
  });

  it('lets the model put a menu under its answer (show_menu), built by the server', async () => {
    await say('ai', 'أهلا وسهلا بك.');
    await say('customer', 'شنو عندكم؟');
    fake.replies.push({ toolCalls: [{ name: 'show_menu', input: { menu: 'categories' } }], usage: { input: 100, output: 10 } }, { text: 'تفضل، هذه فئات منتجاتنا:', usage: { input: 100, output: 10 } });
    await agent.runTurn(shopId(), conversationId, NOON);
    const sent = await aiMessages();
    expect(sent.slice(-2).map((m) => m.kind)).toEqual(['text', 'choices']);
  });

  it('puts « confirm the order » buttons under the order summary', async () => {
    await say('ai', 'أهلا وسهلا بك.');
    await say('customer', 'smiti Salima, 0662481973, agadir hay salam rue 5, bghit bague soleil');
    const variant = await db().selectFrom('variants').select('id').where('product_id', '=', productId).executeTakeFirstOrThrow();
    fake.replies.push(
      { toolCalls: [{ name: 'upsert_order_draft', input: { items: [{ variant: `v_${variant.id.slice(0, 8)}`, quantity: 1 }], recipient_name: 'Salima', recipient_phone: '0662481973', city_text: 'agadir', address: 'Hay Salam rue 5' } }], usage: { input: 100, output: 10 } },
      { toolCalls: [{ name: 'request_confirmation', input: {} }], usage: { input: 100, output: 10 } },
      { text: 'إليك ملخص طلبك، يرجى مراجعته.', usage: { input: 100, output: 10 } },
    );
    await agent.runTurn(shopId(), conversationId, NOON);
    const recap = (await aiMessages()).find((m) => m.kind === 'recap')!;
    expect((recap.payload as { choices?: { items: { id: string }[] } }).choices?.items.map((i) => i.id)).toEqual(['confirm:yes', 'confirm:edit']);

    // Her tap on « تأكيد الطلب » sends the order to the seller, by the server itself.
    fake.calls = [];
    await say('customer', 'تأكيد الطلب', 'confirm:yes');
    await agent.runTurn(shopId(), conversationId, NOON);
    expect(fake.calls).toHaveLength(0);
    const order = await db().selectFrom('orders').select('status').where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
    expect(order.status).toBe('to_validate');
    expect((await aiMessages()).at(-1)!.body).toContain('تم تسجيل طلبك');
  });

  it('sends nothing clickable when the shop turned the menus off', async () => {
    await db().updateTable('shop_settings').set({ quick_replies_enabled: false }).where('shop_id', '=', shopId()).execute();
    try {
      await say('customer', 'السلام عليكم');
      fake.replies.push({ text: 'وعليكم السلام، أهلا وسهلا بك.', usage: { input: 100, output: 10 } });
      await agent.runTurn(shopId(), conversationId, NOON);
      expect((await aiMessages()).map((m) => m.kind)).toEqual(['text']);
      await say('customer', 'المنتجات', 'm:cats');
      fake.replies.push({ text: 'لدينا خواتم.', usage: { input: 100, output: 10 } });
      await agent.runTurn(shopId(), conversationId, NOON);
      expect(fake.calls).toHaveLength(2);
    } finally {
      await db().updateTable('shop_settings').set({ quick_replies_enabled: true }).where('shop_id', '=', shopId()).execute();
    }
  });
});

describe('sending clickable choices to WhatsApp', () => {
  it('sends reply buttons and a list in the format of the Cloud API', async () => {
    const graph = await startFakeGraph('t');
    try {
      const client = new GraphClient({ WHATSAPP_ACCESS_TOKEN: 't', WHATSAPP_GRAPH_BASE_URL: graph.baseUrl, WHATSAPP_GRAPH_VERSION: 'v23.0' } as Env);
      await client.sendInteractive('123', '212600000000', 'اختر:', { type: 'buttons', items: [{ id: 'm:offers', title: 'العروض والباقات' }] });
      await client.sendInteractive('123', '212600000000', 'الفئات:', { type: 'list', button: 'الفئات', items: [{ id: 'c:1', title: 'Bagues', description: '3 منتجات' }] });
      expect(graph.sent[0]!.body).toMatchObject({ type: 'interactive', interactive: { type: 'button', body: { text: 'اختر:' }, action: { buttons: [{ type: 'reply', reply: { id: 'm:offers', title: 'العروض والباقات' } }] } } });
      expect(graph.sent[1]!.body).toMatchObject({ type: 'interactive', interactive: { type: 'list', action: { button: 'الفئات', sections: [{ rows: [{ id: 'c:1', title: 'Bagues', description: '3 منتجات' }] }] } } });
    } finally {
      await graph.close();
    }
  });
});
