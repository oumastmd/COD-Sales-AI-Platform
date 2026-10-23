import type { Metal, ProductCategory } from '../../../database/types.js';

export const METAL_LABEL: Record<Metal, string> = { gold: 'Doré', silver: 'Argenté', rose: 'Or rose' };

export const CATEGORY_LABEL: Record<ProductCategory, string> = {
  ring: 'bague',
  necklace: 'collier',
  bracelet: 'bracelet',
  earrings: "boucles d'oreilles",
  jewelry_set: 'parure',
  bangle: 'jonc',
};

/** Short, stable reference the model uses to name a variant or a pack in a tool call (the start of its id). */
export const variantRef = (id: string): string => `v_${id.slice(0, 8)}`;
export const packRef = (id: string): string => `pk_${id.slice(0, 8)}`;
export const productRef = (id: string): string => `p_${id.slice(0, 8)}`;

/** `2026-10-31` → `31/10/2026`. */
export const frenchDate = (isoDate: string): string => isoDate.split('-').reverse().join('/');
