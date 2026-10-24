import { z } from 'zod';
import type { ShopCatalog } from '../../catalog/catalog.service.js';
import { concessionFor } from '../../catalog/concession.js';
import { productRef, variantRef } from '../../catalog/refs.js';
import { priceOrder } from '../../catalog/pricing.js';
import { CITY_NOT_GIVEN, cityWasGiven, defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

// Said to the model whenever a price tool does not know a reference (seen: a product reference p_… passed instead of a variant).
export const BAD_REF_HINT = 'référence inconnue : une ligne se désigne par la référence v_… d\'une VARIANTE du catalogue (bijou + finition + taille) ou pk_… d\'un pack, jamais par p_… ; reprends-la telle qu\'elle est écrite dans le catalogue';

/**
 * To PRICE a line, a jewel's reference (p_…) is as good as a variant's: the price belongs to the jewel, not to its size. The model
 * mixes them up now and then; an order line stays strict (stock depends on the variant).
 */
export function asPricingRef(catalog: ShopCatalog, ref: string): string {
  if (!ref.startsWith('p_')) return ref;
  const variant = catalog.products.find((p) => productRef(p.id) === ref)?.variants[0];
  return variant ? variantRef(variant.id) : ref;
}

export const itemsSchema = z
  .array(z.object({ variant: z.string().describe('Référence v_xxxxxxxx d\'une variante, ou pk_xxxxxxxx d\'un pack'), quantity: z.number().int().min(1).max(20) }))
  .min(1)
  .max(20);

export const computeTotal = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'compute_total',
    "Calcule le total d'une commande : prix, offres en cours, livraison. SEUL moyen d'annoncer un total ou une remise. Sans ville, ne donne que le sous-total.",
    z.object({ items: itemsSchema, city_text: z.string().max(120).optional().describe('La ville de livraison, si la cliente l\'a donnée') }),
    async ({ items, city_text }) => {
      const catalog = await deps.catalogs.catalogFor(deps.database.db, state.shopId, state.today);
      const match = city_text ? await deps.delivery.resolveCity(deps.database.db, state.shopId, city_text) : null;
      const city = match?.status === 'found' ? match.city : null;
      if (city_text && match && !(await cityWasGiven(deps, state, [city_text, ...(match.status === 'unknown' ? [] : [match.city.name, ...match.city.altNames])]))) return CITY_NOT_GIVEN;
      const concession = await concessionFor(deps.database.db, state.shopId, state.conversationId);
      const result = priceOrder(catalog, items.map((i) => ({ ref: asPricingRef(catalog, i.variant), quantity: i.quantity })), city, concession);
      if (!result.ok) return { ok: false, error: result.error, ref: result.ref, ...(result.error === 'unknown_ref' ? { next: BAD_REF_HINT } : {}) };
      return {
        ok: true,
        lines: result.lines.map((l) => ({ ref: l.ref, name: l.name, finish: l.metal, size: l.sizeLabel, quantity: l.quantity, unitPriceDh: l.unitPriceDh, lineTotalDh: l.lineTotalDh })),
        subtotalDh: result.subtotalDh,
        discountDh: result.discountDh,
        negotiatedDiscountDh: result.concessionDh,
        offer: result.offer?.name ?? null,
        freeShipping: result.freeShipping,
        city: result.city?.name ?? null,
        deliveryHours: result.city?.deliveryHours ?? null,
        deliveryFeeDh: result.deliveryFeeDh,
        totalDh: result.totalDh,
        ...(match && match.status !== 'found' ? { cityStatus: match.status, next: 'escalate avec reason city : aucun tarif ni total livraison compris' } : {}),
      };
    },
  );
