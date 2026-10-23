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

export { packRef, productRef, variantRef } from '../../catalog/refs.js';

/** `2026-10-31` → `31/10/2026`. */
export const frenchDate = (isoDate: string): string => isoDate.split('-').reverse().join('/');
