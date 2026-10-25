import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { CatalogService } from '../src/modules/catalog/catalog.service.js';
import { variantRef } from '../src/modules/catalog/refs.js';
import { priceOrder } from '../src/modules/catalog/pricing.js';
import { startBackend } from './support/app.js';
import { addProduct } from './support/fixtures.js';

describe('generic catalog (local database)', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  const shopId = () => backend.shop.shopId;
  const db = () => backend.database.db;

  beforeAll(async () => {
    backend = await startBackend();
  });
  afterAll(() => backend.stop());

  it('groups products by active category and labels their variants by their options', async () => {
    const perfume = await addProduct(db(), shopId(), { name: 'Eau de rose', category: 'Parfums', price_dh: '250', option1_name: 'Contenance', option2_name: null });
    const kettle = await addProduct(db(), shopId(), { name: 'Bouilloire', category: 'Petit électroménager', price_dh: '180', option1_name: null, option2_name: null });
    const shirt = await addProduct(db(), shopId(), { name: 'T-shirt', category: 'Vêtements', price_dh: '90', option1_name: 'Couleur', option2_name: 'Taille' });
    await db().insertInto('variants').values([
      { shop_id: shopId(), product_id: perfume.id, option1: '100 ml', stock: 4 },
      { shop_id: shopId(), product_id: perfume.id, option1: '50 ml', stock: 2 },
      { shop_id: shopId(), product_id: kettle.id, stock: 7 },
      { shop_id: shopId(), product_id: shirt.id, option1: 'Noir', option2: 'M', stock: 3 },
      { shop_id: shopId(), product_id: shirt.id, option1: 'Noir', option2: 'L', stock: 0 },
    ]).execute();

    const catalog = await backend.get(CatalogService).catalogFor(db(), shopId(), '2026-10-25');
    expect(catalog.categories.map((c) => c.name)).toEqual(['Parfums', 'Petit électroménager', 'Vêtements']);
    const byName = (name: string) => catalog.products.find((p) => p.name === name)!;

    expect(byName('Eau de rose')).toMatchObject({ categoryName: 'Parfums', optionNames: ['Contenance'] });
    expect(byName('Eau de rose').variants.map((v) => v.label)).toEqual(['100 ml', '50 ml']);
    // A product without option has one variant, with an empty label.
    expect(byName('Bouilloire')).toMatchObject({ categoryName: 'Petit électroménager', optionNames: [] });
    expect(byName('Bouilloire').variants).toMatchObject([{ options: [], label: '', stock: 7 }]);
    // Two options: both values, joined.
    expect(byName('T-shirt').variants.map((v) => ({ options: v.options, label: v.label }))).toEqual([
      { options: ['Noir', 'L'], label: 'Noir · L' },
      { options: ['Noir', 'M'], label: 'Noir · M' },
    ]);

    // An inactive category takes its products out of the catalog.
    await db().updateTable('categories').set({ active: false }).where('shop_id', '=', shopId()).where('name', '=', 'Parfums').execute();
    const reduced = await backend.get(CatalogService).catalogFor(db(), shopId(), '2026-10-25');
    expect(reduced.categories.map((c) => c.name)).not.toContain('Parfums');
    expect(reduced.products.map((p) => p.name)).not.toContain('Eau de rose');
  });

  it('prices a line with the label of its variant, and an order keeps that label when the variant is renamed', async () => {
    const product = await addProduct(db(), shopId(), { name: 'Sac', category: 'Sacs', price_dh: '300', option1_name: 'Couleur', option2_name: null });
    const variant = await db().insertInto('variants').values({ shop_id: shopId(), product_id: product.id, option1: 'Rouge', stock: 5 }).returning('id').executeTakeFirstOrThrow();
    const catalog = await backend.get(CatalogService).catalogFor(db(), shopId(), '2026-10-25');
    const priced = priceOrder(catalog, [{ ref: variantRef(variant.id), quantity: 1 }], null);
    expect(priced).toMatchObject({ ok: true, lines: [{ name: 'Sac', variantLabel: 'Rouge', unitPriceDh: 300 }] });

    const order = { id: await backend.shop.order() };
    await db().insertInto('order_items').values({ shop_id: shopId(), order_id: order.id, variant_id: variant.id, product_id: product.id, product_name: 'Sac', variant_label: 'Rouge', quantity: 1, unit_price_dh: '300' }).execute();

    await db().updateTable('variants').set({ option1: 'Bordeaux' }).where('id', '=', variant.id).execute();
    const line = await db().selectFrom('order_items').select('variant_label').where('order_id', '=', order.id).executeTakeFirstOrThrow();
    expect(line.variant_label).toBe('Rouge');
  });
});
