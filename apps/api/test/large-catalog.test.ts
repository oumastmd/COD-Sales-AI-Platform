import type { ToolSet } from 'ai';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { SalesContextService } from '../src/modules/sales-agent/context/sales-context.service.js';
import { LARGE_CATALOG_PRODUCTS } from '../src/modules/sales-agent/context/fixed-part.js';
import { SalesToolsFactory } from '../src/modules/sales-agent/tools/sales-tools.factory.js';
import { TurnState } from '../src/modules/sales-agent/tools/turn-state.js';
import { allowedAmounts, isAllowed } from '../src/modules/sales-agent/checks/amounts.js';
import { startBackend } from './support/app.js';
import { addProduct } from './support/fixtures.js';

const NOON = new Date('2026-10-23T12:00:00Z');
const TODAY = '2026-10-23';
const CATEGORIES = ['Parfums', 'Petit électroménager', 'Vêtements', 'Maison'];

describe('a catalog too big for the prompt (120 generated products)', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let conversationId: string;
  const shopId = () => backend.shop.shopId;
  const db = () => backend.database.db;

  beforeAll(async () => {
    backend = await startBackend();
    const conversation = await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow();
    conversationId = conversation.id;
    for (let i = 1; i <= 120; i++) {
      const product = await addProduct(db(), shopId(), {
        name: i === 77 ? 'Mixeur plongeant Atlas' : `Produit ${i} ${CATEGORIES[i % 4]}`,
        category: CATEGORIES[i % 4]!,
        price_dh: String(100 + i),
        option1_name: 'Couleur',
        option2_name: null,
        best_seller: i % 10 === 0,
      });
      await db().insertInto('variants').values([
        { shop_id: shopId(), product_id: product.id, option1: 'Noir', stock: 5 },
        { shop_id: shopId(), product_id: product.id, option1: 'Blanc', stock: 0 },
      ]).execute();
      if (i === 77) await db().updateTable('products').set({ alt_names: ['blender', 'خلاط'] }).where('id', '=', product.id).execute();
    }
  }, 120_000);
  afterAll(async () => {
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await backend.stop();
  });

  async function turn() {
    const context = await backend.get(SalesContextService).build(db(), shopId(), conversationId, { now: NOON });
    const state = new TurnState(shopId(), conversationId, context, TODAY);
    const tools: ToolSet = backend.get(SalesToolsFactory).forTurn(state);
    const call = async (name: string, input: object): Promise<any> => (tools[name] as any).execute(input, { toolCallId: 't', messages: [] });
    return { context, state, tools, call };
  }

  it('keeps the prompt small: categories with their best sellers, and a pointer to search_products', async () => {
    const { context } = await turn();
    expect(context.catalog.products).toHaveLength(120);
    expect(context.catalog.products.length).toBeGreaterThan(LARGE_CATALOG_PRODUCTS);
    // The fixed rules alone are about 10,000 characters; the 120 products add little (listing them all would add ~25,000).
    expect(context.system.length).toBeLessThan(18_000);
    expect(context.system).toContain('Le catalogue compte 120 produits');
    expect(context.system).toContain('search_products');
    for (const category of CATEGORIES) expect(context.system).toContain(`### ${category} (30 produits)`);
    // Three products per category, best sellers first.
    const section = context.system.split('### Parfums (30 produits)')[1]!.split('###')[0]!;
    expect(section.trim().split('\n')).toHaveLength(3);
    expect(section).toContain('meilleure vente');
    // The variants are not in the prompt: they come from the search.
    expect(context.system).not.toContain('RUPTURE');
  });

  it('is deterministic, like the small catalog', async () => {
    const a = (await turn()).context.system;
    const b = (await turn()).context.system;
    expect(a).toBe(b);
  });

  it('offers search_products only when the catalog is large', async () => {
    const { tools } = await turn();
    expect(Object.keys(tools)).toContain('search_products');
  });

  it('finds a product by another name, with its variants, stock and price', async () => {
    const { call } = await turn();
    const byAltName = await call('search_products', { query: 'blender' });
    expect(byAltName).toMatchObject({ ok: true, total: 1, results: [{ name: 'Mixeur plongeant Atlas', priceDh: 177, options: ['Couleur'] }] });
    expect(byAltName.results[0].variants).toMatchObject([{ label: 'Blanc', inStock: false }, { label: 'Noir', inStock: true }]);
    expect((await call('search_products', { query: 'خلاط' })).total).toBe(1);
    // A name the shop never had.
    expect(await call('search_products', { query: 'trampoline' })).toMatchObject({ ok: true, total: 0, results: [] });
  });

  it('still finds the product when the customer adds words or writes a plural', async () => {
    const { call } = await turn();
    const result = await call('search_products', { query: 'bghit mixeurs plongeants pas cher' });
    expect(result.results[0]).toMatchObject({ name: 'Mixeur plongeant Atlas' });
  });

  it('filters by category, caps the number of results and refuses an empty search', async () => {
    const { call } = await turn();
    const result = await call('search_products', { category: 'parfum', limit: 4 });
    expect(result.total).toBe(30);
    expect(result.results).toHaveLength(4);
    expect(result.results.every((r: { category: string }) => r.category === 'Parfums')).toBe(true);
    expect(await call('search_products', {})).toMatchObject({ ok: false, error: 'empty_search' });
  });

  it('lets the reply quote a price that came from the search', async () => {
    const { state, call, context } = await turn();
    await call('search_products', { query: 'blender' });
    expect(state.amounts.has(177)).toBe(true);
    expect(isAllowed(177, allowedAmounts(state.amounts, context.catalog, context.cities))).toBe(true);
    // Only the shop's prices and what the tools returned: a figure of the model's own is refused.
    expect(isAllowed(999, allowedAmounts(state.amounts, context.catalog, context.cities))).toBe(false);
  });
});

describe('a small catalog keeps everything in the prompt', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  const db = () => backend.database.db;
  beforeAll(async () => {
    backend = await startBackend();
    const product = await addProduct(db(), backend.shop.shopId, { name: 'Bague', price_dh: '99' });
    await db().insertInto('variants').values({ shop_id: backend.shop.shopId, product_id: product.id, option1: 'Doré', option2: '54', stock: 1 }).execute();
  });
  afterAll(async () => backend.stop());

  it('has no search_products and lists the variants', async () => {
    const conversation = await db().insertInto('conversations').values({ shop_id: backend.shop.shopId, customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow();
    const context = await backend.get(SalesContextService).build(db(), backend.shop.shopId, conversation.id, { now: NOON });
    const state = new TurnState(backend.shop.shopId, conversation.id, context, TODAY);
    expect(Object.keys(backend.get(SalesToolsFactory).forTurn(state))).not.toContain('search_products');
    expect(context.system).toContain('Doré · 54');
    expect(context.system).not.toContain('search_products');
    await db().deleteFrom('conversations').where('shop_id', '=', backend.shop.shopId).execute();
  });
});
