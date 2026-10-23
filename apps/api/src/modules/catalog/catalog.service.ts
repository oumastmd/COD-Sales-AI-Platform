import { Injectable, NotFoundException } from '@nestjs/common';
import { sql } from 'kysely';
import type { Db } from '../../database/database.service.js';
import type { Metal, OfferKind, ProductCategory } from '../../database/types.js';

export interface CatalogVariant {
  id: string;
  metal: Metal;
  sizeLabel: string | null;
  inStock: boolean;
  stock: number;
  hasPhoto: boolean;
}

export interface CatalogProduct {
  id: string;
  name: string;
  category: ProductCategory;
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

export interface ShopCatalog {
  products: CatalogProduct[];
  packs: CatalogPack[];
  /** Offers running on `today`: switched on and within their dates. */
  offers: CatalogOffer[];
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
   * Everything the AI may sell, in a stable order (jewel order of the shop, then finish and size). `today` is the shop's
   * local date (`2026-10-23`): it decides which offers are running. Read only.
   */
  async catalogFor(db: Db, shopId: string, today: string): Promise<ShopCatalog> {
    const products = await db
      .selectFrom('products')
      .selectAll()
      .where('shop_id', '=', shopId)
      .where('active', '=', true)
      .orderBy('sort_order')
      .orderBy('name')
      .orderBy('id')
      .execute();
    const variants = await db.selectFrom('variants').selectAll().where('shop_id', '=', shopId).orderBy('metal').orderBy('size_label').orderBy('id').execute();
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
      products: products.map((p) => ({
        id: p.id,
        name: p.name,
        category: p.category,
        description: p.description,
        priceDh: Number(p.price_dh),
        bestSeller: p.best_seller,
        altNames: p.alt_names,
        sellingPoints: p.selling_points,
        hasVideo: p.video_path !== null,
        variants: variants
          .filter((v) => v.product_id === p.id)
          .map((v) => ({ id: v.id, metal: v.metal, sizeLabel: v.size_label, inStock: v.stock > 0, stock: v.stock, hasPhoto: v.photo_path !== null })),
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
  async mediaOf(db: Db, shopId: string, variantId: string): Promise<{ productId: string; productName: string; metal: Metal; photoPath: string | null; videoPath: string | null } | null> {
    const row = await db
      .selectFrom('variants')
      .innerJoin('products', (join) => join.onRef('products.id', '=', 'variants.product_id').onRef('products.shop_id', '=', 'variants.shop_id'))
      .select(['products.id as product_id', 'products.name as product_name', 'variants.metal', 'variants.photo_path', 'products.video_path'])
      .where('variants.id', '=', variantId)
      .where('variants.shop_id', '=', shopId)
      .executeTakeFirst();
    return row ? { productId: row.product_id, productName: row.product_name, metal: row.metal, photoPath: row.photo_path, videoPath: row.video_path } : null;
  }
}
