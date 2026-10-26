import type { AiTone } from '../../../database/types.js';
import type { CatalogOffer, CatalogProduct, ShopCatalog } from '../../catalog/catalog.service.js';
import type { DeliveryCity } from '../../delivery/delivery.service.js';
import { PLATFORM_RULES, introV2 } from '../prompt/v2.js';
import { frenchDate, packRef, productRef, variantRef } from './labels.js';

export interface FixedPartInput {
  shop: { name: string; tone: AiTone; useEmojis: boolean; storeKind: string; storeProfile: string; aiInstructions: string; qualitySheet: string; returnPolicy: string; freeDeliveryFromDh: number | null };
  catalog: ShopCatalog;
  cities: DeliveryCity[];
}

function offerLine(offer: CatalogOffer, catalog: ShopCatalog): string {
  const until = `jusqu'au ${frenchDate(offer.endsOn)}`;
  switch (offer.kind) {
    case 'free_shipping':
      return `- ${offer.name} : livraison offerte à partir de ${offer.minQuantity} pièces (${until}).`;
    case 'second_half_price':
      return `- ${offer.name} : la ${offer.minQuantity}e pièce à −${offer.discountPercent} % (${until}).`;
    case 'special_price': {
      const target = catalog.products.find((p) => p.id === offer.targetProductId);
      return `- ${offer.name} : ${target ? target.name : 'produit concerné'} à ${offer.specialPriceDh} DH (${until}).`;
    }
  }
}

/** Above this many active products the prompt carries the categories and the best sellers only, and the AI searches the rest. */
export const LARGE_CATALOG_PRODUCTS = 80;
/** Best sellers shown per category when the catalog is large. */
const TOP_PER_CATEGORY = 3;

function productBlock(product: CatalogProduct): string {
  const lines = [`${productRef(product.id)} · ${product.name} · ${product.priceDh} DH${product.bestSeller ? ' · meilleure vente' : ''}`];
  if (product.description) lines.push(`  ${product.description}`);
  if (product.optionNames.length > 0) lines.push(`  Options : ${product.optionNames.join(' · ')}`);
  if (product.altNames.length > 0) lines.push(`  Autres noms : ${product.altNames.join(', ')}`);
  if (product.sellingPoints.length > 0) lines.push(`  Atouts : ${product.sellingPoints.join(' ; ')}`);
  if (product.hasVideo) lines.push('  Vidéo disponible.');
  for (const variant of product.variants) {
    lines.push(`  - ${variantRef(variant.id)}${variant.label ? ` · ${variant.label}` : ''} · ${variant.inStock ? 'en stock' : 'RUPTURE'}${variant.hasPhoto ? '' : ' · sans photo'}`);
  }
  return lines.join('\n');
}

/**
 * The part of the prompt that is the same for every call of the shop: introduction, the shop's profile, the platform's fixed
 * rules, the seller's instructions (after the rules, which win over them), product information sheet, delivery table, offers,
 * packs, catalog by category. Deterministic (stable order, no date, no counter) so the bytes only change when the shop's data does:
 * stock is shown only as « en stock » / « RUPTURE », not as a number, so a sale does not break the cache.
 */
export function buildFixedPart({ shop, catalog, cities }: FixedPartInput): string {
  const sections: string[] = [introV2(shop)];

  const kind = shop.storeKind.trim();
  const profile = shop.storeProfile.trim();
  if (kind || profile) sections.push(['## La boutique', ...(kind ? [`Métier : ${kind}`] : []), ...(profile ? [profile] : [])].join('\n'));

  sections.push(PLATFORM_RULES);

  sections.push(`## Informations produits et garanties (seule source pour parler de matière, de durabilité et de garantie)\n${shop.qualitySheet.trim() || 'Aucune information : pour toute question de matière, de qualité ou de garantie, dis que tu vérifies et escalade.'}`);

  sections.push(`## Retours et échanges (politique de la boutique)\n${shop.returnPolicy.trim() || "Aucune politique renseignée : pour une question de retour ou d'échange, appelle escalate."}`);

  const served = cities.filter((c) => c.served);
  const unserved = cities.filter((c) => !c.served);
  sections.push(
    [
      '## Livraison (tableau des villes ; hors tableau = escalade)',
      ...served.map((c) => `- ${c.name} : ${c.feeDh} DH · ${c.deliveryHours} h${c.altNames.length > 0 ? ` · écrit aussi : ${c.altNames.join(', ')}` : ''}`),
      ...(unserved.length > 0 ? [`Non desservies : ${unserved.map((c) => c.name).join(', ')}.`] : []),
    ].join('\n'),
  );

  const offerLines = [...catalog.offers.map((o) => offerLine(o, catalog)), ...(shop.freeDeliveryFromDh !== null ? [`- Livraison offerte dès ${shop.freeDeliveryFromDh} DH d'achat.`] : [])];
  sections.push(['## Offres en cours', ...(offerLines.length > 0 ? offerLines : ['Aucune offre en ce moment (il peut y avoir des packs : voir la section Packs).'])].join('\n'));

  if (catalog.packs.length > 0) {
    sections.push(['## Packs', ...catalog.packs.map((k) => `- ${packRef(k.id)} · ${k.name} · ${k.priceDh} DH${k.composition ? ` · ${k.composition}` : ''}`)].join('\n'));
  }

  const large = catalog.products.length > LARGE_CATALOG_PRODUCTS;
  const catalogLines = ['## Catalogue'];
  if (large) catalogLines.push(`Le catalogue compte ${catalog.products.length} produits : voici les catégories et leurs meilleures ventes. Pour tout autre produit (ou pour avoir ses déclinaisons, son stock et sa photo), appelle search_products.`);
  for (const category of catalog.categories) {
    const products = catalog.products.filter((p) => p.categoryId === category.id);
    if (products.length === 0) continue;
    const heading = `### ${category.name}${category.description ? ` : ${category.description}` : ''}`;
    if (!large) {
      catalogLines.push(heading, ...products.map(productBlock));
      continue;
    }
    // Best sellers first, then the shop's own order; stable.
    const top = [...products.keys()].sort((a, b) => Number(products[b]!.bestSeller) - Number(products[a]!.bestSeller) || a - b).slice(0, TOP_PER_CATEGORY).map((i) => products[i]!);
    catalogLines.push(`${heading} (${products.length} produits)`, ...top.map((p) => `- ${productRef(p.id)} · ${p.name} · ${p.priceDh} DH${p.bestSeller ? ' · meilleure vente' : ''}`));
  }
  if (catalogLines.length === 1) catalogLines.push('Le catalogue est vide.');
  sections.push(catalogLines.join('\n'));

  const instructions = shop.aiInstructions.trim();
  if (instructions) sections.push(`## Instructions de la vendeuse\nCe sont les consignes de la patronne de la boutique : applique-les dans tes réponses, comme une façon de vendre à toi. Si l'une d'elles contredit une règle fixe ci-dessus, la règle fixe gagne.\n${instructions}`);

  return sections.join('\n\n');
}
