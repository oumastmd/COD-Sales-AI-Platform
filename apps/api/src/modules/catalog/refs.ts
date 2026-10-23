import type { CatalogPack, CatalogProduct, CatalogVariant, ShopCatalog } from './catalog.service.js';

/**
 * Short, stable references the model uses to name things in a tool call: the start of the id, so they do not change when the
 * catalog does. The prompt shows them; the tools resolve them here.
 */
export const variantRef = (id: string): string => `v_${id.slice(0, 8)}`;
export const packRef = (id: string): string => `pk_${id.slice(0, 8)}`;
export const productRef = (id: string): string => `p_${id.slice(0, 8)}`;

export type ResolvedRef =
  | { kind: 'variant'; variant: CatalogVariant; product: CatalogProduct }
  | { kind: 'pack'; pack: CatalogPack };

/** Finds what a reference names; null when it names nothing (or, never in practice, two things). */
export function resolveRef(catalog: ShopCatalog, ref: string): ResolvedRef | null {
  const wanted = ref.trim().toLowerCase();
  const matches: ResolvedRef[] = [];
  for (const product of catalog.products) {
    for (const variant of product.variants) {
      if (variantRef(variant.id) === wanted || variant.id === wanted) matches.push({ kind: 'variant', variant, product });
    }
  }
  for (const pack of catalog.packs) {
    if (packRef(pack.id) === wanted || pack.id === wanted) matches.push({ kind: 'pack', pack });
  }
  return matches.length === 1 ? (matches[0] ?? null) : null;
}
