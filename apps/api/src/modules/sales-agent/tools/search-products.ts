import { z } from 'zod';
import type { CatalogProduct } from '../../catalog/catalog.service.js';
import { normalizeText } from '../../../text/normalize.js';
import { productRef, variantRef } from '../context/labels.js';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

const MAX_RESULTS = 10;

/** « parfums » finds « Parfum », « bijoux » finds « bijou ». */
const singular = (word: string) => (word.length > 3 && /[sx]$/.test(word) ? word.slice(0, -1) : word);

/**
 * How well a product answers the words: 0 = not at all; a word in the name counts most, then its other names, then its
 * description. Words the product does not have count for nothing (« parfum femme pas cher » still finds « Parfum Rose »).
 */
function score(product: CatalogProduct, words: string[]): number {
  const name = normalizeText(product.name);
  const alt = normalizeText(product.altNames.join(' '));
  const description = normalizeText(`${product.description} ${product.sellingPoints.join(' ')} ${product.categoryName}`);
  let total = 0;
  for (const word of words.map(singular)) total += name.includes(word) ? 3 : alt.includes(word) ? 2 : description.includes(word) ? 1 : 0;
  return total;
}

/**
 * For a catalog too big for the prompt: finds products by words (name, other names, description) and/or category. Read only;
 * the prices it returns are the catalog's, and the amounts the reply may quote.
 */
export const searchProducts = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'search_products',
    "Cherche des produits du catalogue (le prompt n'en montre que les catégories et les meilleures ventes). À appeler quand la cliente demande un produit qui n'est pas dans la liste, ou quand tu as besoin des déclinaisons (références v_…), du stock ou de la photo d'un produit. Donne des mots (nom, autre nom, usage) et/ou une catégorie.",
    z.object({
      query: z.string().max(100).optional().describe('Mots cherchés : nom du produit, autre nom, usage'),
      category: z.string().max(60).optional().describe('Nom (ou début du nom) d\'une catégorie du catalogue'),
      limit: z.number().int().min(1).max(MAX_RESULTS).optional(),
    }),
    async ({ query, category, limit }) => {
      const catalog = await deps.catalogs.catalogFor(deps.database.db, state.shopId, state.today);
      const words = normalizeText(query ?? '').split(' ').filter((w) => w.length >= 2);
      const wantedCategory = normalizeText(category ?? '');
      if (words.length === 0 && !wantedCategory) return { ok: false, error: 'empty_search', next: 'donne au moins un mot ou une catégorie' };
      const inCategory = catalog.products.filter((p) => !wantedCategory || normalizeText(p.categoryName).startsWith(wantedCategory) || normalizeText(p.categoryName).includes(wantedCategory));
      const ranked = inCategory
        .map((product, position) => ({ product, position, points: words.length === 0 ? 1 : score(product, words) }))
        .filter((r) => r.points > 0)
        .sort((a, b) => b.points - a.points || Number(b.product.bestSeller) - Number(a.product.bestSeller) || a.position - b.position);
      const shown = ranked.slice(0, limit ?? 5);
      if (shown.length === 0) return { ok: true, total: 0, results: [], next: "aucun produit trouvé : dis-le simplement, propose une catégorie du catalogue ou demande-lui de préciser ; n'invente jamais un produit" };
      return {
        ok: true,
        total: ranked.length,
        results: shown.map(({ product }) => ({
          product: productRef(product.id),
          name: product.name,
          category: product.categoryName,
          priceDh: product.priceDh,
          bestSeller: product.bestSeller,
          options: product.optionNames,
          variants: product.variants.map((v) => ({ ref: variantRef(v.id), label: v.label, inStock: v.inStock, hasPhoto: v.hasPhoto })),
        })),
        ...(ranked.length > shown.length ? { next: `il y a ${ranked.length - shown.length} autre(s) résultat(s) : précise la recherche si besoin` } : {}),
      };
    },
  );
