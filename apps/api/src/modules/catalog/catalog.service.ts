import { Injectable, NotFoundException } from '@nestjs/common';
import { sql } from 'kysely';
import type { Db } from '../../database/database.service.js';
import type { OfferKind } from '../../database/types.js';

export interface CatalogVariant {
  id: string;
  /** Values of the product's options, in order (`['Doré', '54']`); empty for a product without option. */
  options: string[];
  /** The values joined for people (`Doré · 54`); empty for a product without option. */
  label: string;
  inStock: boolean;
  stock: number;
  hasPhoto: boolean;
}

export interface CatalogProduct {
  id: string;
  name: string;
  categoryId: string;
  categoryName: string;
  /** Names of the options of its variants (`['Finition', 'Taille']`); empty when it has a single variant. */
  optionNames: string[];
  description: string;
  priceDh: number;
  bestSeller: boolean;
  altNames: string[];
  sellingPoints: string[];
  hasVideo: boolean;
  variants: CatalogVariant[];
}

export interface CatalogPack {
  id: string;
  name: string;
  composition: string;
  priceDh: number;
}

export interface CatalogOffer {
  id: string;
  name: string;
  kind: OfferKind;
  minQuantity: number | null;
  discountPercent: number | null;
  specialPriceDh: number | null;
  targetProductId: string | null;
  endsOn: string;
}

export interface CatalogCategory {
  id: string;
  name: string;
  description: string;
}

export interface ShopCatalog {
  /** Active categories, in the seller's order. A product of an inactive category is not in the catalog. */
  categories: CatalogCategory[];
  products: CatalogProduct[];
  packs: CatalogPack[];
  /** Offers running on `today`: switched on and within their dates. */
  offers: CatalogOffer[];
}

/** The label of a variant as people read it: its option values joined (`Doré · 54`); empty without option. */
export function variantLabel(option1: string | null, option2: string | null): string {
  return [option1, option2].filter((o): o is string => o !== null && o !== '').join(' · ');
}

function variantOptions(option1: string | null, option2: string | null): { options: string[]; label: string } {
  return { options: [option1, option2].filter((o): o is string => o !== null), label: variantLabel(option1, option2) };
}

@Injectable()
export class CatalogService {
  /**
   * Adds `delta` (negative to take) to the stock of a variant of the shop, never below 0, and returns the new stock.
   * A relative change in one statement: it cannot undo what another caller just did.
   * (The SQL function `adjust_stock` is the same rule for the app; it checks `auth.uid()`, which the API does not have.)
   */
  async adjustStock(db: Db, shopId: string, variantId: string, delta: number): Promise<number> {
    const row = await db
      .updateTable('variants')
      .set({ stock: sql<number>`greatest(0, stock + ${delta})` })
      .where('id', '=', variantId)
      .where('shop_id', '=', shopId)
      .returning('stock')
      .executeTakeFirst();
    if (!row) throw new NotFoundException('variant not found');
    return row.stock;
  }

  /**
   * Everything the AI may sell, in a stable order (categories and products in the seller's order, then the options of the variants). `today` is the shop's
   * local date (`2026-10-23`): it decides which offers are running. Read only.
   */
  async catalogFor(db: Db, shopId: string, today: string): Promise<ShopCatalog> {
    const categories = await db.selectFrom('categories').selectAll().where('shop_id', '=', shopId).where('active', '=', true).orderBy('sort_order').orderBy('name').orderBy('id').execute();
    const categoryById = new Map(categories.map((c) => [c.id, c]));
    const rows = await db
      .selectFrom('products')
      .selectAll()
      .where('shop_id', '=', shopId)
      .where('active', '=', true)
      .orderBy('sort_order')
      .orderBy('name')
      .orderBy('id')
      .execute();
    const products = rows.filter((p) => categoryById.has(p.category_id));
    const variants = await db.selectFrom('variants').selectAll().where('shop_id', '=', shopId).orderBy('option1').orderBy('option2').orderBy('id').execute();
    const packs = await db.selectFrom('packs').selectAll().where('shop_id', '=', shopId).where('active', '=', true).orderBy('sort_order').orderBy('name').orderBy('id').execute();
    const offers = await db
      .selectFrom('offers')
      .selectAll()
      .where('shop_id', '=', shopId)
      .where('active', '=', true)
      .where(sql<boolean>`starts_on <= ${today}::date and ends_on >= ${today}::date`)
      .orderBy('starts_on')
      .orderBy('name')
      .orderBy('id')
      .execute();
    return {
      categories: categories.map((c) => ({ id: c.id, name: c.name, description: c.description })),
      products: products.map((p) => ({
        id: p.id,
        name: p.name,
        categoryId: p.category_id,
        categoryName: categoryById.get(p.category_id)?.name ?? '',
        optionNames: [p.option1_name, p.option2_name].filter((n): n is string => n !== null),
        description: p.description,
        priceDh: Number(p.price_dh),
        bestSeller: p.best_seller,
        altNames: p.alt_names,
        sellingPoints: p.selling_points,
        hasVideo: p.video_path !== null,
        variants: variants
          .filter((v) => v.product_id === p.id)
          .map((v) => ({ id: v.id, ...variantOptions(v.option1, v.option2), inStock: v.stock > 0, stock: v.stock, hasPhoto: v.photo_path !== null })),
      })),
      packs: packs.map((k) => ({ id: k.id, name: k.name, composition: k.composition, priceDh: Number(k.price_dh) })),
      offers: offers.map((o) => ({
        id: o.id,
        name: o.name,
        kind: o.kind,
        minQuantity: o.min_quantity,
        discountPercent: o.discount_percent,
        specialPriceDh: o.special_price_dh === null ? null : Number(o.special_price_dh),
        targetProductId: o.target_product_id,
        endsOn: String(o.ends_on),
      })),
    };
  }

  /** Where the real photo of a variant and the video of its jewel are stored (null when the shop has none). */
  async mediaOf(db: Db, shopId: string, variantId: string): Promise<{ productId: string; productName: string; variantLabel: string; photoPath: string | null; videoPath: string | null } | null> {
    const row = await db
      .selectFrom('variants')
      .innerJoin('products', (join) => join.onRef('products.id', '=', 'variants.product_id').onRef('products.shop_id', '=', 'variants.shop_id'))
      .select(['products.id as product_id', 'products.name as product_name', 'variants.option1', 'variants.option2', 'variants.photo_path', 'products.video_path'])
      .where('variants.id', '=', variantId)
      .where('variants.shop_id', '=', shopId)
      .executeTakeFirst();
    return row ? { productId: row.product_id, productName: row.product_name, variantLabel: variantLabel(row.option1, row.option2), photoPath: row.photo_path, videoPath: row.video_path } : null;
  }
}
