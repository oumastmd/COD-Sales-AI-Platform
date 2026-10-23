import { z } from 'zod';
import { priceOrder } from '../../catalog/pricing.js';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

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
      const result = priceOrder(catalog, items.map((i) => ({ ref: i.variant, quantity: i.quantity })), city);
      if (!result.ok) return { ok: false, error: result.error, ref: result.ref };
      return {
        ok: true,
        lines: result.lines.map((l) => ({ ref: l.ref, name: l.name, finish: l.metal, size: l.sizeLabel, quantity: l.quantity, unitPriceDh: l.unitPriceDh, lineTotalDh: l.lineTotalDh })),
        subtotalDh: result.subtotalDh,
        discountDh: result.discountDh,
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
