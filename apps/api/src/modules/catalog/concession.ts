import type { Db } from '../../database/database.service.js';
import type { PriceConcession } from './pricing.js';

/**
 * What applies to this conversation's prices besides the catalog: the discount the AI already conceded to this customer (it only
 * goes up, and only through the negotiation tool) and the shop's free-delivery basket.
 */
export async function concessionFor(db: Db, shopId: string, conversationId: string): Promise<PriceConcession> {
  const row = await db
    .selectFrom('conversations')
    .innerJoin('shop_settings', 'shop_settings.shop_id', 'conversations.shop_id')
    .select(['conversations.concession_percent', 'shop_settings.free_delivery_from_dh'])
    .where('conversations.id', '=', conversationId)
    .where('conversations.shop_id', '=', shopId)
    .executeTakeFirst();
  if (!row) return { percent: 0, freeDeliveryFromDh: null };
  return { percent: Number(row.concession_percent), freeDeliveryFromDh: row.free_delivery_from_dh === null ? null : Number(row.free_delivery_from_dh) };
}
