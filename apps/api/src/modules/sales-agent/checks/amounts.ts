import type { ShopCatalog } from '../../catalog/catalog.service.js';
import type { DeliveryCity } from '../../delivery/delivery.service.js';

const ARABIC_DIGITS = '٠١٢٣٤٥٦٧٨٩';
const PERSIAN_DIGITS = '۰۱۲۳۴۵۶۷۸۹';

/** Digits of every script turned into 0-9; letters lower-cased and stripped of accents and Arabic marks. */
function plain(text: string): string {
  return text
    .normalize('NFKD')
    .replace(/[\u0300-\u036f\u064b-\u065f\u0670\u0640]/g, '')
    .toLowerCase()
    .replace(/[\u0660-\u0669]/g, (d) => String(ARABIC_DIGITS.indexOf(d)))
    .replace(/[\u06f0-\u06f9]/g, (d) => String(PERSIAN_DIGITS.indexOf(d)))
    .replace(/[أإآٱ]/g, 'ا')
    .replace(/\u066b/g, ',');
}

const CURRENCY = '(?:dhs?|mad|dirhams?|dirham|درهم|دراهم|دره|dh\\.?)';
const PRICE_WORD = '(?:prix|price|total|taman|tmn|thaman|ثمن|سعر|السعر|بسعر|المجموع|مجموع)';
// 1.200 · 1 200 · 1,200 · 129 · 129,50 · 129.5
const NUMBER = '(\\d{1,3}(?:[ .,\\u00a0]\\d{3})+(?:[.,]\\d{1,2})?|\\d+(?:[.,]\\d{1,2})?)';

function toNumber(raw: string): number {
  const compact = raw.replace(/[\s ]/g, '');
  // « 1.200 » and « 1,200 » are thousands; « 129,5 » and « 129.50 » are decimals.
  const thousands = /^\d{1,3}([.,]\d{3})+$/.test(compact);
  if (thousands) return Number(compact.replace(/[.,]/g, ''));
  const withGroups = /^\d{1,3}([.,]\d{3})+[.,]\d{1,2}$/.exec(compact);
  if (withGroups) return Number(compact.replace(/[.,](?=\d{3}(?:[.,]|$))/g, '').replace(',', '.'));
  return Number(compact.replace(',', '.'));
}

/**
 * Every figure of the reply that is given as a price: a number next to a currency (« 129 DH », « 129 dh », « درهم 129 »,
 * « ١٢٩ درهم ») or after a word like « prix » or « total ». Other numbers (sizes, hours, quantities) are not amounts.
 */
export function pricesIn(text: string): number[] {
  const t = plain(text);
  const found: number[] = [];
  const patterns = [
    new RegExp(`${NUMBER}\\s*${CURRENCY}(?![a-z])`, 'g'),
    new RegExp(`${CURRENCY}\\s*:?\\s*${NUMBER}`, 'g'),
    // Not « سعر 3 خواتم » (the price of 3 rings): a number followed by a word is a quantity; « السعر 129 درهم » is caught above.
    new RegExp(`${PRICE_WORD}\\s*(?:est|est de|de|:|=|b|ب)?\\s*${NUMBER}(?!\\d|\\s*[a-z\\u0621-\\u064a])`, 'g'),
  ];
  for (const pattern of patterns) for (const match of t.matchAll(pattern)) if (match[1]) found.push(toNumber(match[1]));
  return found;
}

/**
 * The amounts a reply may quote: those the tools produced this turn, plus the plain prices of the shop (jewels, packs, delivery
 * fees, fixed-price offers). Nothing the model computed itself can be in this set.
 */
export function allowedAmounts(produced: Iterable<number>, catalog: ShopCatalog, cities: DeliveryCity[]): Set<number> {
  const allowed = new Set<number>(produced);
  for (const product of catalog.products) allowed.add(product.priceDh);
  for (const pack of catalog.packs) allowed.add(pack.priceDh);
  for (const offer of catalog.offers) if (offer.specialPriceDh !== null) allowed.add(offer.specialPriceDh);
  for (const city of cities) if (city.served) allowed.add(city.feeDh);
  return allowed;
}

export const isAllowed = (amount: number, allowed: Set<number>): boolean => [...allowed].some((value) => Math.abs(value - amount) < 0.005);
