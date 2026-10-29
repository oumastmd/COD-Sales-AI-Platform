import type { Db } from '../../../database/database.service.js';
import type { ShopCatalog } from '../../catalog/catalog.service.js';
import { packRef, productRef } from '../../catalog/refs.js';
import { CHOICE, categoriesMenu, categoryMenu, mainMenu, offersMenu, packMenu, productMenu, type Menu } from './menus.js';

/** The taps the server answers by itself, with no AI call: browsing the catalog. Ordering, confirming, a human: the agent answers. */
export function isBrowseChoice(id: string): boolean {
  return [CHOICE.main, CHOICE.offers, CHOICE.categories].includes(id as never) || /^[ckp]:/.test(id);
}

/**
 * The menu for a key: a tap (`m:offers`, `c:…`, `p:p_…`, `k:pk_…`) or what the agent asked for (`main`, `offers`, `categories`,
 * `category`, `product`, `pack` with a reference). Null when there is nothing to show (an empty catalog, an unknown reference).
 */
export async function buildMenu(db: Db, shopId: string, catalog: ShopCatalog, key: string, ref?: string): Promise<Menu | null> {
  const wanted = (ref ?? '').trim().toLowerCase();
  switch (key) {
    case CHOICE.main:
    case 'main':
      return mainMenu();
    case CHOICE.offers:
    case 'offers':
      return offersMenu(catalog);
    case CHOICE.categories:
    case 'categories':
      return categoriesMenu(catalog);
    case 'category': {
      const category = catalog.categories.find((c) => c.id.startsWith(wanted) || c.name.toLowerCase() === wanted);
      return category ? categoryMenu(catalog, category.id) : null;
    }
    case 'product':
      return productFor(catalog, wanted);
    case 'pack':
      return packFor(db, shopId, catalog, wanted);
  }
  if (key.startsWith('c:')) return categoryMenu(catalog, key);
  if (key.startsWith('p:')) return productFor(catalog, key.slice(2));
  if (key.startsWith('k:')) return packFor(db, shopId, catalog, key.slice(2));
  return null;
}

function productFor(catalog: ShopCatalog, ref: string): Menu | null {
  const product = catalog.products.find((p) => productRef(p.id) === ref || p.id === ref || p.variants.some((v) => `v_${v.id.slice(0, 8)}` === ref));
  return product ? productMenu(product) : null;
}

async function packFor(db: Db, shopId: string, catalog: ShopCatalog, ref: string): Promise<Menu | null> {
  const pack = catalog.packs.find((k) => packRef(k.id) === ref || k.id === ref);
  if (!pack) return null;
  const items = await db.selectFrom('pack_items').select('product_id').where('shop_id', '=', shopId).where('pack_id', '=', pack.id).execute();
  return packMenu(catalog, pack, items.map((i) => i.product_id));
}
