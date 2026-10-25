import { describe, expect, it } from 'vitest';
import type { DeliveryCity } from '../delivery/delivery.service.js';
import type { CatalogOffer, CatalogProduct, ShopCatalog } from './catalog.service.js';
import { priceOrder } from './pricing.js';
import { packRef, variantRef } from './refs.js';

const product = (id: string, name: string, priceDh: number): CatalogProduct => ({
  id: `${id}0000000-0000-4000-8000-000000000000`,
  name,
  categoryId: 'cat1',
  categoryName: 'Bagues',
  optionNames: ['Finition', 'Taille'],
  description: '',
  priceDh,
  bestSeller: false,
  altNames: [],
  sellingPoints: [],
  hasVideo: false,
  variants: [{ id: `${id}aaaaaaa-0000-4000-8000-000000000000`, options: ['Doré', '54'], label: 'Doré · 54', inStock: true, stock: 5, hasPhoto: true }],
});
const RING = product('11111111', 'Bague Soleil', 99);
const SET = product('22222222', 'Parure Lune', 199);
const BRACELET = product('33333333', 'Bracelet Étoile', 79);
const ref = (p: CatalogProduct) => variantRef(p.variants[0]!.id);
const offer = (partial: Partial<CatalogOffer> & Pick<CatalogOffer, 'kind'>): CatalogOffer => ({ id: 'o1', name: 'Offre', minQuantity: null, discountPercent: null, specialPriceDh: null, targetProductId: null, endsOn: '2026-10-31', ...partial });
const catalog = (offers: CatalogOffer[] = []): ShopCatalog => ({ categories: [], products: [RING, SET, BRACELET], packs: [{ id: '44444444-0000-4000-8000-000000000000', name: 'Pack Duo', composition: '', priceDh: 250 }], offers });
const AGADIR: DeliveryCity = { id: 'c1', name: 'Agadir', altNames: [], feeDh: 19, deliveryHours: 24, served: true };
const FREE_SHIPPING = offer({ id: 'free', name: '2 pièces = livraison gratuite', kind: 'free_shipping', minQuantity: 2 });
const HALF = offer({ id: 'half', name: 'La 2e pièce à −50 %', kind: 'second_half_price', minQuantity: 2, discountPercent: 50 });

function total(offers: CatalogOffer[], items: { p: CatalogProduct; quantity: number }[], city: DeliveryCity | null = AGADIR) {
  const result = priceOrder(catalog(offers), items.map((i) => ({ ref: ref(i.p), quantity: i.quantity })), city);
  if (!result.ok) throw new Error(result.error);
  return result;
}

describe('computing the total of an order', () => {
  it('adds the price and the delivery of the city', () => {
    const r = total([], [{ p: SET, quantity: 1 }]);
    expect(r).toMatchObject({ subtotalDh: 199, discountDh: 0, deliveryFeeDh: 19, totalDh: 218, offer: null, freeShipping: false });
    expect(r.city).toEqual({ id: 'c1', name: 'Agadir', deliveryHours: 24 });
  });

  it('gives no total, and no fee, while the city is not known or not served', () => {
    expect(total([], [{ p: SET, quantity: 1 }], null)).toMatchObject({ subtotalDh: 199, deliveryFeeDh: null, totalDh: null, city: null });
    expect(total([], [{ p: SET, quantity: 1 }], { ...AGADIR, served: false })).toMatchObject({ deliveryFeeDh: null, totalDh: null });
  });

  it('offers the delivery from the quantity of the offer', () => {
    expect(total([FREE_SHIPPING], [{ p: RING, quantity: 1 }])).toMatchObject({ deliveryFeeDh: 19, totalDh: 118, freeShipping: false });
    const two = total([FREE_SHIPPING], [{ p: RING, quantity: 1 }, { p: BRACELET, quantity: 1 }]);
    expect(two).toMatchObject({ subtotalDh: 178, deliveryFeeDh: 0, totalDh: 178, freeShipping: true, offer: { id: 'free' } });
  });

  it('takes the discount off the cheaper piece of each pair', () => {
    // 199 + 79: the 79 piece is halved → 39.5
    expect(total([HALF], [{ p: SET, quantity: 1 }, { p: BRACELET, quantity: 1 }])).toMatchObject({ discountDh: 39.5, totalDh: 257.5, offer: { id: 'half' } });
    // 3 pieces make one full pair only
    expect(total([HALF], [{ p: RING, quantity: 3 }])).toMatchObject({ subtotalDh: 297, discountDh: 49.5 });
    // 4 pieces make two pairs
    expect(total([HALF], [{ p: RING, quantity: 4 }])).toMatchObject({ discountDh: 99 });
  });

  it('applies a fixed price to its jewel only', () => {
    const special = offer({ id: 'sp', kind: 'special_price', specialPriceDh: 179, targetProductId: SET.id });
    expect(total([special], [{ p: SET, quantity: 2 }, { p: RING, quantity: 1 }])).toMatchObject({ subtotalDh: 497, discountDh: 40, totalDh: 476 });
    expect(total([special], [{ p: RING, quantity: 1 }])).toMatchObject({ discountDh: 0, offer: null });
  });

  it('applies the best discount offer only, and the free delivery on top', () => {
    const special = offer({ id: 'sp', kind: 'special_price', specialPriceDh: 150, targetProductId: SET.id });
    const r = total([HALF, special, FREE_SHIPPING], [{ p: SET, quantity: 1 }, { p: BRACELET, quantity: 1 }]);
    // special: 49 off; half: 39.5 off → special wins; delivery free
    expect(r).toMatchObject({ discountDh: 49, deliveryFeeDh: 0, totalDh: 229, offer: { id: 'sp' }, freeShipping: true });
  });

  it('prices a pack as one article that offers do not touch', () => {
    const r = priceOrder(catalog([HALF, FREE_SHIPPING]), [{ ref: packRef('44444444-0000-4000-8000-000000000000'), quantity: 2 }], AGADIR);
    expect(r).toMatchObject({ ok: true, pieces: 0, subtotalDh: 500, discountDh: 0, deliveryFeeDh: 19, totalDh: 519 });
  });

  it('refuses what it does not know', () => {
    expect(priceOrder(catalog(), [], AGADIR)).toEqual({ ok: false, error: 'empty_order' });
    expect(priceOrder(catalog(), [{ ref: 'v_deadbeef', quantity: 1 }], AGADIR)).toEqual({ ok: false, error: 'unknown_ref', ref: 'v_deadbeef' });
    expect(priceOrder(catalog(), [{ ref: ref(RING), quantity: 0 }], AGADIR)).toMatchObject({ ok: false, error: 'bad_quantity' });
    expect(priceOrder(catalog(), [{ ref: ref(RING), quantity: 21 }], AGADIR)).toMatchObject({ ok: false, error: 'bad_quantity' });
  });

  it('rounds to the cent', () => {
    const odd = offer({ id: 'odd', kind: 'second_half_price', minQuantity: 2, discountPercent: 33 });
    const r = total([odd], [{ p: BRACELET, quantity: 2 }]);
    expect(r.discountDh).toBe(26.07);
    expect(r.totalDh).toBe(150.93);
  });
});
