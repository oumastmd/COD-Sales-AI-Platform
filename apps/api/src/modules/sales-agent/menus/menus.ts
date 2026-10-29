import type { CatalogOffer, CatalogPack, CatalogProduct, ShopCatalog } from '../../catalog/catalog.service.js';
import { packRef, productRef } from '../../catalog/refs.js';

/**
 * Clickable menus (WhatsApp interactive messages), built by the server from the catalog: names and prices never come from the
 * model. Meta's limits: 3 reply buttons (title ≤ 20 characters) or a list of 10 rows (title ≤ 24, description ≤ 72), body ≤ 1024.
 * The id of each choice says what the server does when the customer taps it (`handleChoice`).
 */
export interface ChoiceItem {
  id: string;
  title: string;
  description?: string;
}

export interface Choices {
  type: 'buttons' | 'list';
  /** The label of the button that opens a list. */
  button?: string;
  items: ChoiceItem[];
}

export interface Menu {
  body: string;
  choices: Choices;
  /** Photos to send before the menu (`v_…` variants that have one). */
  photoVariantIds?: string[];
}

export const MAX_BUTTONS = 3;
export const MAX_ROWS = 10;
const clip = (text: string, max: number): string => (text.length <= max ? text : `${text.slice(0, max - 1).trimEnd()}…`);
const button = (id: string, title: string): ChoiceItem => ({ id, title: clip(title, 20) });
const row = (id: string, title: string, description?: string): ChoiceItem => ({ id, title: clip(title, 24), ...(description ? { description: clip(description, 72) } : {}) });

/** The ids a customer can send back by tapping. */
export const CHOICE = {
  main: 'm:main',
  offers: 'm:offers',
  categories: 'm:cats',
  human: 'm:human',
  confirm: 'confirm:yes',
  edit: 'confirm:edit',
  category: (id: string) => `c:${id.slice(0, 8)}`,
  product: (id: string) => `p:${productRef(id)}`,
  pack: (id: string) => `k:${packRef(id)}`,
  order: (ref: string) => `o:${ref}`,
} as const;

export function mainMenu(): Menu {
  return {
    body: 'يسعدني مساعدتك، اختر ما يناسبك:',
    choices: { type: 'buttons', items: [button(CHOICE.offers, 'العروض والباقات'), button(CHOICE.categories, 'المنتجات'), button(CHOICE.human, 'التحدث مع البائع')] },
  };
}

function offerText(offer: CatalogOffer, catalog: ShopCatalog): string {
  switch (offer.kind) {
    case 'free_shipping':
      return `التوصيل مجاني ابتداء من ${offer.minQuantity ?? 2} قطع`;
    case 'second_half_price':
      return `القطعة ${offer.minQuantity ?? 2} بتخفيض ${offer.discountPercent ?? 50}٪`;
    case 'special_price': {
      const target = catalog.products.find((p) => p.id === offer.targetProductId);
      return `${target ? target.name : 'منتج'} بـ ${offer.specialPriceDh} درهم`;
    }
  }
}

/** Offers in course (written in the body: they are not something to tap) and the packs (to tap). */
export function offersMenu(catalog: ShopCatalog): Menu | null {
  const offers = catalog.offers.map((o) => `• ${offerText(o, catalog)}`);
  const packs = catalog.packs.slice(0, MAX_ROWS);
  if (packs.length === 0 && offers.length === 0) return null;
  const body = [offers.length > 0 ? `العروض الحالية:\n${offers.join('\n')}` : 'لا توجد عروض حاليا.', packs.length > 0 ? 'اختر باقة لرؤيتها:' : ''].filter(Boolean).join('\n\n');
  if (packs.length === 0) return { body, choices: { type: 'buttons', items: [button(CHOICE.categories, 'المنتجات'), button(CHOICE.human, 'التحدث مع البائع')] } };
  return { body, choices: { type: 'list', button: 'الباقات', items: packs.map((k: CatalogPack) => row(CHOICE.pack(k.id), k.name, `${k.priceDh} درهم${k.composition ? ` · ${k.composition}` : ''}`)) } };
}

export function categoriesMenu(catalog: ShopCatalog): Menu | null {
  const categories = catalog.categories.filter((c) => catalog.products.some((p) => p.categoryId === c.id)).slice(0, MAX_ROWS);
  if (categories.length === 0) return null;
  return {
    body: 'اختر الفئة التي تهمك:',
    choices: {
      type: 'list',
      button: 'الفئات',
      items: categories.map((c) => {
        const count = catalog.products.filter((p) => p.categoryId === c.id).length;
        return row(CHOICE.category(c.id), c.name, `${count} ${count === 1 ? 'منتج' : 'منتجات'}`);
      }),
    },
  };
}

/** The products of a category, best sellers first. */
export function categoryMenu(catalog: ShopCatalog, categoryKey: string): Menu | null {
  const category = catalog.categories.find((c) => CHOICE.category(c.id) === categoryKey || c.id === categoryKey);
  if (!category) return null;
  const products = catalog.products.filter((p) => p.categoryId === category.id).sort((a, b) => Number(b.bestSeller) - Number(a.bestSeller)).slice(0, MAX_ROWS);
  if (products.length === 0) return null;
  return {
    body: `منتجات «${category.name}»، اختر منتجا لرؤية صورته وسعره:`,
    choices: { type: 'list', button: 'المنتجات', items: products.map((p) => row(CHOICE.product(p.id), p.name, `${p.priceDh} درهم${p.bestSeller ? ' · الأكثر طلبا' : ''}`)) },
  };
}

export function productMenu(product: CatalogProduct): Menu {
  const photo = product.variants.find((v) => v.hasPhoto);
  const options = product.variants.filter((v) => v.inStock && v.label).slice(0, 3).map((v) => v.label);
  const lines = [`${product.name}: ${product.priceDh} درهم.`, ...(options.length > 0 ? [`متوفر: ${options.join('، ')}.`] : []), 'الدفع عند الاستلام، ويمكنك فتح الطرد قبل الدفع.'];
  return {
    body: lines.join('\n'),
    choices: { type: 'buttons', items: [button(CHOICE.order(productRef(product.id)), 'اطلب الآن'), button(CHOICE.categories, 'منتجات أخرى'), button(CHOICE.offers, 'العروض والباقات')] },
    ...(photo ? { photoVariantIds: [photo.id] } : {}),
  };
}

export function packMenu(catalog: ShopCatalog, pack: CatalogPack, productIdsInPack: string[]): Menu {
  const photos = productIdsInPack
    .map((id) => catalog.products.find((p) => p.id === id)?.variants.find((v) => v.hasPhoto)?.id)
    .filter((id): id is string => id !== undefined)
    .slice(0, 3);
  return {
    body: `${pack.name}: ${pack.priceDh} درهم.${pack.composition ? `\n${pack.composition}` : ''}\nالدفع عند الاستلام، ويمكنك فتح الطرد قبل الدفع.`,
    choices: { type: 'buttons', items: [button(CHOICE.order(packRef(pack.id)), 'اطلب الآن'), button(CHOICE.offers, 'باقات أخرى'), button(CHOICE.categories, 'المنتجات')] },
    ...(photos.length > 0 ? { photoVariantIds: photos } : {}),
  };
}

/** Under the order summary: confirm in one tap. */
export function confirmChoices(): Choices {
  return { type: 'buttons', items: [button(CHOICE.confirm, 'تأكيد الطلب'), button(CHOICE.edit, 'تعديل الطلب')] };
}

/** What a tap means for the agent, written in its history (« [choix : …] ») so it knows what she picked. */
export function describeChoice(id: string, catalog: ShopCatalog): string {
  if (id === CHOICE.confirm) return 'elle confirme le récapitulatif (bouton « تأكيد الطلب ») : appelle confirm_order';
  if (id === CHOICE.edit) return "elle veut modifier sa commande : demande-lui ce qu'elle veut changer";
  if (id === CHOICE.human) return 'elle veut parler au vendeur : appelle handoff_to_human';
  if (id.startsWith('o:')) {
    const ref = id.slice(2);
    const product = catalog.products.find((p) => productRef(p.id) === ref);
    const pack = catalog.packs.find((k) => packRef(k.id) === ref);
    return `elle veut commander ${product ? `le produit ${product.name} (${ref})` : pack ? `le pack ${pack.name} (${ref})` : ref} : continue la prise de commande (déclinaison si besoin, puis nom, téléphone, ville, adresse)`;
  }
  return `elle a choisi « ${id} »`;
}
