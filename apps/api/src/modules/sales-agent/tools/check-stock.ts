import { z } from 'zod';
import { resolveRef } from '../../catalog/refs.js';
import { METAL_LABEL } from '../context/labels.js';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

const LOW_STOCK = 2;

export const checkStock = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'check_stock',
    "Stock réel d'une variante (bijou + finition + taille). À appeler avant de promettre un bijou ou quand la cliente demande s'il en reste.",
    z.object({ variant: z.string().describe('Référence de la variante dans le catalogue, du type v_1a2b3c4d') }),
    async ({ variant }) => {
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
      };
    },
  );
