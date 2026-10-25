export { packRef, productRef, variantRef } from '../../catalog/refs.js';

/** `2026-10-31` → `31/10/2026`. */
export const frenchDate = (isoDate: string): string => isoDate.split('-').reverse().join('/');
