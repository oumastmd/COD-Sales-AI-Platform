import { z } from 'zod';
import { resolveRef } from '../../catalog/refs.js';
import { METAL_LABEL, variantRef } from '../context/labels.js';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

const LOW_STOCK = 2;

export const checkStock = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'check_stock',
    "Stock réel d'une variante (bijou + finition + taille). À appeler avant de promettre un bijou, quand la cliente demande s'il en reste, et pour toute QUANTITÉ demandée (passe quantity) : le résultat dit si c'est assez, combien il y en a, et le stock des autres tailles et finitions du même bijou.",
    z.object({
      variant: z.string().describe('Référence de la variante dans le catalogue, du type v_1a2b3c4d'),
      quantity: z.number().int().min(1).max(50).optional().describe('La quantité que la cliente demande'),
    }),
    async ({ variant, quantity }) => {
      const catalog = await deps.catalogs.catalogFor(deps.database.db, state.shopId, state.today);
      const resolved = resolveRef(catalog, variant);
      if (resolved?.kind !== 'variant') return { ok: false, error: 'unknown_variant' };
      const { product, variant: found } = resolved;
      return {
        ok: true,
        product: product.name,
        finish: METAL_LABEL[found.metal],
        size: found.sizeLabel,
        inStock: found.inStock,
        stock: found.stock,
        lowStock: found.stock > 0 && found.stock <= LOW_STOCK,
        ...(quantity !== undefined ? { requested: quantity, enough: found.stock >= quantity } : {}),
        // Her quantity may be spread over sizes: the exact stock of the others, and the total of the jewel, so nothing is guessed.
        otherVariants: product.variants.filter((v) => v.id !== found.id).map((v) => ({ ref: variantRef(v.id), finish: METAL_LABEL[v.metal], size: v.sizeLabel, stock: v.stock })),
        productStockTotal: product.variants.reduce((sum, v) => sum + v.stock, 0),
      };
    },
  );
