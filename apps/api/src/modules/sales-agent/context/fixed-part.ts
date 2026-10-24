import type { AiTone } from '../../../database/types.js';
import type { CatalogOffer, CatalogProduct, ShopCatalog } from '../../catalog/catalog.service.js';
import type { DeliveryCity } from '../../delivery/delivery.service.js';
import { instructionsV1 } from '../prompt/v1.js';
import { CATEGORY_LABEL, METAL_LABEL, frenchDate, packRef, productRef, variantRef } from './labels.js';

export interface FixedPartInput {
  shop: { name: string; tone: AiTone; useEmojis: boolean; qualitySheet: string; returnPolicy: string; freeDeliveryFromDh: number | null };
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
      return `- ${offer.name} : ${target ? target.name : 'bijou concerné'} à ${offer.specialPriceDh} DH (${until}).`;
    }
  }
}

function productBlock(product: CatalogProduct): string {
  const lines = [`${productRef(product.id)} · ${product.name} (${CATEGORY_LABEL[product.category]}) · ${product.priceDh} DH${product.bestSeller ? ' · meilleure vente' : ''}`];
  if (product.description) lines.push(`  ${product.description}`);
  if (product.altNames.length > 0) lines.push(`  Autres noms : ${product.altNames.join(', ')}`);
  if (product.sellingPoints.length > 0) lines.push(`  Atouts : ${product.sellingPoints.join(' ; ')}`);
  if (product.hasVideo) lines.push('  Vidéo disponible.');
  for (const variant of product.variants) {
    const size = variant.sizeLabel ? ` · taille ${variant.sizeLabel}` : '';
    lines.push(`  - ${variantRef(variant.id)} · ${METAL_LABEL[variant.metal]}${size} · ${variant.inStock ? 'en stock' : 'RUPTURE'}${variant.hasPhoto ? '' : ' · sans photo'}`);
  }
  return lines.join('\n');
}

/**
 * The part of the prompt that is the same for every call of the shop: instructions, quality sheet, delivery table, offers,
 * packs, catalog. Deterministic (stable order, no date, no counter) so the bytes only change when the shop's data does:
 * stock is shown only as « en stock » / « RUPTURE », not as a number, so a sale does not break the cache.
 */
export function buildFixedPart({ shop, catalog, cities }: FixedPartInput): string {
  const sections: string[] = [instructionsV1(shop)];

  sections.push(`## Qualité et garantie (seule source pour parler de matière et de durabilité)\n${shop.qualitySheet.trim() || 'Aucune information : pour toute question de qualité, dis que tu vérifies et escalade.'}`);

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

  sections.push(['## Catalogue', ...(catalog.products.length > 0 ? catalog.products.map(productBlock) : ['Le catalogue est vide.'])].join('\n'));

  return sections.join('\n\n');
}
