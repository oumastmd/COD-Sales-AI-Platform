import { randomUUID } from 'node:crypto';
import type { Kysely } from 'kysely';
import type { DB, OrderStatus } from '../../src/database/types.js';

/** A throw-away shop with a customer, a courier and orders; `cleanup` removes everything it created. */
export async function createShop(db: Kysely<DB>) {
  const shop = await db.insertInto('shops').values({ name: `Test ${randomUUID().slice(0, 8)}` }).returning('id').executeTakeFirstOrThrow();
  // Clickable menus off: the tests of the agent count the messages it sends; the menus have their own tests (menus.test.ts).
  await db.updateTable('shop_settings').set({ quick_replies_enabled: false }).where('shop_id', '=', shop.id).execute();
  const customer = await db
    .insertInto('customers')
    .values({ shop_id: shop.id, name: 'Cliente test', wa_id: `2126${Math.floor(10000000 + Math.random() * 89999999)}` })
    .returning('id')
    .executeTakeFirstOrThrow();
  const courier = await db
    .insertInto('couriers')
    .values({ shop_id: shop.id, name: 'Livreur test', sort_order: 1 })
    .returning('id')
    .executeTakeFirstOrThrow();

  let nextNumber = 1001;

  return {
    shopId: shop.id,
    customerId: customer.id,
    courierId: courier.id,
    async order(status: OrderStatus = 'to_validate'): Promise<string> {
      const row = await db
        .insertInto('orders')
        .values({ shop_id: shop.id, customer_id: customer.id, number: nextNumber++, status, subtotal_dh: '100', total_dh: '119', delivery_fee_dh: '19', city_name: 'Agadir' })
        .returning('id')
        .executeTakeFirstOrThrow();
      return row.id;
    },
    async cleanup(): Promise<void> {
      // Orders reference customers with ON DELETE RESTRICT: they go first.
      await db.deleteFrom('orders').where('shop_id', '=', shop.id).execute();
      await db.deleteFrom('shops').where('id', '=', shop.id).execute();
    },
  };
}

/**
 * A product of the shop in a category (created on first use), with the options of the jewels of the demo
 * (« Finition », « Taille ») unless told otherwise. `price_dh` is a string like the database column.
 */
export async function addProduct(
  db: Kysely<DB>,
  shopId: string,
  values: { name: string; price_dh: string; category?: string; option1_name?: string | null; option2_name?: string | null; video_path?: string | null; best_seller?: boolean; sort_order?: number },
): Promise<{ id: string; category_id: string }> {
  const { category = 'Bagues', option1_name = 'Finition', option2_name = 'Taille', ...rest } = values;
  const existing = await db.selectFrom('categories').select('id').where('shop_id', '=', shopId).where('name', '=', category).executeTakeFirst();
  const categoryId = existing?.id ?? (await db.insertInto('categories').values({ shop_id: shopId, name: category, sort_order: (await db.selectFrom('categories').select('id').where('shop_id', '=', shopId).execute()).length + 1 }).returning('id').executeTakeFirstOrThrow()).id;
  return db.insertInto('products').values({ shop_id: shopId, category_id: categoryId, option1_name, option2_name, sort_order: 1, ...rest }).returning(['id', 'category_id']).executeTakeFirstOrThrow();
}
