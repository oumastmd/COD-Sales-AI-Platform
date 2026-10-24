import type { DeliveryCity } from '../delivery/delivery.service.js';
import type { CatalogOffer, ShopCatalog } from './catalog.service.js';
import { packRef, resolveRef, variantRef } from './refs.js';

export interface PricingLineInput {
  ref: string;
  quantity: number;
}

export interface PricedLine {
  ref: string;
  kind: 'variant' | 'pack';
  variantId: string | null;
  packId: string | null;
  productId: string | null;
  name: string;
  metal: 'gold' | 'silver' | 'rose' | null;
  sizeLabel: string | null;
  quantity: number;
  /** Catalog price of one piece, before any offer. */
  unitPriceDh: number;
  lineTotalDh: number;
}

export type PricingResult =
  | {
      ok: true;
      lines: PricedLine[];
      /** Jewels counted for the offers (a pack is one article, not counted). */
      pieces: number;
      subtotalDh: number;
      discountDh: number;
      /** The offer that gave the discount, else the one that made the delivery free, else none. */
      offer: { id: string; name: string } | null;
      freeShipping: boolean;
      /** What the negotiation took off the goods (included in `discountDh`). */
      concessionDh: number;
      /** Null while the city is not known (or not served): no fee is ever guessed. */
      deliveryFeeDh: number | null;
      totalDh: number | null;
      city: { id: string; name: string; deliveryHours: number } | null;
    }
  | { ok: false; error: 'empty_order' | 'unknown_ref' | 'bad_quantity'; ref?: string };

/**
 * What the AI conceded in this conversation, and the shop's free-delivery basket: both are settings and server state, never
 * something the model writes. `percent` comes off the goods once the running offers are taken off.
 */
export interface PriceConcession {
  percent: number;
  freeDeliveryFromDh: number | null;
}

const round2 = (value: number): number => Math.round(value * 100) / 100;

interface Piece {
  productId: string;
  priceDh: number;
}

/** What an offer takes off the subtotal for these pieces (0 when it does not apply). */
function discountOf(offer: CatalogOffer, pieces: Piece[]): number {
  if (offer.kind === 'special_price' && offer.specialPriceDh !== null) {
    return pieces.filter((p) => p.productId === offer.targetProductId).reduce((sum, p) => sum + Math.max(0, p.priceDh - (offer.specialPriceDh ?? p.priceDh)), 0);
  }
  if (offer.kind === 'second_half_price' && offer.minQuantity !== null && offer.discountPercent !== null) {
    // Groups of `minQuantity` pieces, dearest first; the cheapest piece of each full group gets the discount.
    const prices = pieces.map((p) => p.priceDh).sort((a, b) => b - a);
    let total = 0;
    for (let end = offer.minQuantity; end <= prices.length; end += offer.minQuantity) total += ((prices[end - 1] ?? 0) * (offer.discountPercent ?? 0)) / 100;
    return total;
  }
  return 0;
}

/**
 * The total of an order, computed by the server only: prices from the catalog, the best running discount offer (offers do not
 * add up), free delivery when an offer's quantity is reached, and the delivery fee of the city. Pure: same input, same output.
 * `city` is a city of the delivery table that the shop serves, or null while it is not known.
 */
export function priceOrder(catalog: ShopCatalog, items: PricingLineInput[], city: DeliveryCity | null, concession: PriceConcession | null = null): PricingResult {
  if (items.length === 0) return { ok: false, error: 'empty_order' };
  const lines: PricedLine[] = [];
  const pieces: Piece[] = [];
  for (const item of items) {
    if (!Number.isInteger(item.quantity) || item.quantity < 1 || item.quantity > 20) return { ok: false, error: 'bad_quantity', ref: item.ref };
    const resolved = resolveRef(catalog, item.ref);
    if (!resolved) return { ok: false, error: 'unknown_ref', ref: item.ref };
    if (resolved.kind === 'variant') {
      const { product, variant } = resolved;
      lines.push({
        ref: variantRef(variant.id),
        kind: 'variant',
        variantId: variant.id,
        packId: null,
        productId: product.id,
        name: product.name,
        metal: variant.metal,
        sizeLabel: variant.sizeLabel,
        quantity: item.quantity,
        unitPriceDh: product.priceDh,
        lineTotalDh: round2(product.priceDh * item.quantity),
      });
      for (let i = 0; i < item.quantity; i++) pieces.push({ productId: product.id, priceDh: product.priceDh });
    } else {
      const { pack } = resolved;
      lines.push({ ref: packRef(pack.id), kind: 'pack', variantId: null, packId: pack.id, productId: null, name: pack.name, metal: null, sizeLabel: null, quantity: item.quantity, unitPriceDh: pack.priceDh, lineTotalDh: round2(pack.priceDh * item.quantity) });
    }
  }

  const subtotalDh = round2(lines.reduce((sum, l) => sum + l.lineTotalDh, 0));
  let best: { offer: CatalogOffer; discount: number } | null = null;
  for (const offer of catalog.offers) {
    const discount = round2(discountOf(offer, pieces));
    if (discount > (best?.discount ?? 0)) best = { offer, discount };
  }
  const freeShippingOffer = catalog.offers.find((o) => o.kind === 'free_shipping' && o.minQuantity !== null && pieces.length >= o.minQuantity) ?? null;
  const offerDiscountDh = best?.discount ?? 0;
  // Whole dirhams: a merchant quotes 330, not 329.97.
  const concessionDh = concession && concession.percent > 0 ? Math.round(((subtotalDh - offerDiscountDh) * concession.percent) / 100) : 0;
  const discountDh = round2(offerDiscountDh + concessionDh);
  const basketReaches = concession?.freeDeliveryFromDh != null && subtotalDh - discountDh >= concession.freeDeliveryFromDh;
  const freeDelivery = freeShippingOffer !== null || basketReaches;
  const deliveryFeeDh = city && city.served ? (freeDelivery ? 0 : city.feeDh) : null;
  const chosen = best?.offer ?? freeShippingOffer;
  return {
    ok: true,
    lines,
    pieces: pieces.length,
    subtotalDh,
    discountDh,
    offer: chosen ? { id: chosen.id, name: chosen.name } : null,
    freeShipping: freeDelivery,
    concessionDh,
    deliveryFeeDh,
    totalDh: deliveryFeeDh === null ? null : round2(subtotalDh - discountDh + deliveryFeeDh),
    city: city && city.served ? { id: city.id, name: city.name, deliveryHours: city.deliveryHours } : null,
  };
}
