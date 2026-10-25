import { describe, expect, it } from 'vitest';
import { priceOrder } from './pricing.js';
import type { ShopCatalog } from './catalog.service.js';
import { variantRef } from './refs.js';
import type { DeliveryCity } from '../delivery/delivery.service.js';

const catalog = {
  products: [{ id: 'p1', name: 'Bague Soleil', categoryId: 'cat1', categoryName: 'Bagues', optionNames: ['Finition', 'Taille'], priceDh: 99, bestSeller: false, description: '', altNames: [], sellingPoints: [], hasVideo: false, variants: [{ id: 'aaaaaaaa-0000-0000-0000-000000000001', options: ['Doré', '54'], label: 'Doré · 54', stock: 9, inStock: true, hasPhoto: false }] }],
  packs: [],
  offers: [],
} as unknown as ShopCatalog;
const agadir = { id: 'c1', name: 'Agadir', altNames: [], feeDh: 19, deliveryHours: 24, served: true } as DeliveryCity;
const items = [{ ref: variantRef('aaaaaaaa-0000-0000-0000-000000000001'), quantity: 3 }];

describe('the price of an order with a concession', () => {
  it('takes the conceded percent off the goods in whole dirhams, never off the delivery', () => {
    const result = priceOrder(catalog, items, agadir, { percent: 4, freeDeliveryFromDh: null });
    expect(result).toMatchObject({ ok: true, subtotalDh: 297, concessionDh: 12, discountDh: 12, deliveryFeeDh: 19, totalDh: 304 });
  });

  it('is the catalog price when nothing was conceded', () => {
    expect(priceOrder(catalog, items, agadir)).toMatchObject({ concessionDh: 0, discountDh: 0, totalDh: 316 });
  });

  it('makes delivery free from the basket the seller set, after the discount', () => {
    expect(priceOrder(catalog, items, agadir, { percent: 0, freeDeliveryFromDh: 297 })).toMatchObject({ freeShipping: true, deliveryFeeDh: 0, totalDh: 297 });
    expect(priceOrder(catalog, items, agadir, { percent: 10, freeDeliveryFromDh: 297 })).toMatchObject({ freeShipping: false, deliveryFeeDh: 19, totalDh: 286 });
  });

  it('gives no total without a city, and still the discount on the goods', () => {
    expect(priceOrder(catalog, items, null, { percent: 4, freeDeliveryFromDh: null })).toMatchObject({ totalDh: null, discountDh: 12 });
  });
});
