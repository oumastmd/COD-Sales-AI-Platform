import { Injectable, NotFoundException } from '@nestjs/common';
import { sql } from 'kysely';
import type { Db } from '../../database/database.service.js';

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
}
