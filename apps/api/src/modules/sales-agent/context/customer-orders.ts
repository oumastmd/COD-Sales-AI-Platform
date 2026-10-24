import type { Db } from '../../../database/database.service.js';
import type { OrderStatus } from '../../../database/types.js';
import { METAL_LABEL } from './labels.js';

/** What the agent tells a customer about where her order stands, per status (French: the model says it in her language). */
export const ORDER_STATUS_FOR_CUSTOMER: Record<OrderStatus, string> = {
  new: 'reçue, pas encore finalisée',
  to_validate: 'reçue, en attente de validation par la boutique (un message de confirmation lui sera envoyé ici)',
  confirmed: 'confirmée par la boutique, en cours de préparation pour l\'expédition',
  preparing: 'en préparation',
  shipped: 'expédiée : elle est en route, le livreur appellera avant de passer',
  delivered: 'livrée',
  paid: 'livrée et payée',
  unreachable: 'le livreur n\'a pas pu la joindre : elle doit répondre à son appel ou nous dire quand le rappeler',
  postponed: 'la livraison est reportée à une date convenue avec la cliente',
  cancelled: 'annulée',
  returned: 'retournée à la boutique',
  duplicate: 'doublon d\'une autre commande, fusionnée',
};

export interface CustomerOrder {
  number: number;
  status: OrderStatus;
  /** The status in words the agent can rely on. */
  statusText: string;
  totalDh: number;
  deliveryFeeDh: number;
  cityName: string | null;
  courierName: string | null;
  /** `YYYY-MM-DD` of the order, and of its last change, in the shop's time zone. */
  orderedOn: string;
  changedOn: string;
  items: { name: string; metal: string | null; size: string | null; quantity: number; unitPriceDh: number }[];
}

const dayIn = (date: Date, timeZone: string): string => new Intl.DateTimeFormat('sv-SE', { timeZone }).format(date);

/**
 * The orders of ONE customer (never another's), the latest first. The agent answers « where is my order ? » from these:
 * a conversation may be days old and the order was validated, prepared and shipped since.
 */
export async function loadCustomerOrders(
  db: Db,
  shopId: string,
  customerId: string,
  options: { sandbox: boolean; timeZone: string; orderNumber?: number; limit?: number },
): Promise<CustomerOrder[]> {
  let query = db
    .selectFrom('orders')
    .leftJoin('couriers', (join) => join.onRef('couriers.id', '=', 'orders.courier_id').onRef('couriers.shop_id', '=', 'orders.shop_id'))
    .select(['orders.id', 'orders.number', 'orders.status', 'orders.total_dh', 'orders.delivery_fee_dh', 'orders.city_name', 'orders.created_at', 'orders.updated_at', 'couriers.name as courier_name'])
    .where('orders.shop_id', '=', shopId)
    .where('orders.customer_id', '=', customerId)
    .where('orders.is_sandbox', '=', options.sandbox)
    // A draft the customer is still building is « Commande en cours », not a placed order.
    .where('orders.status', '!=', 'new');
  if (options.orderNumber !== undefined) query = query.where('orders.number', '=', options.orderNumber);
  const orders = await query.orderBy('orders.created_at', 'desc').limit(options.limit ?? 5).execute();
  if (orders.length === 0) return [];

  const items = await db
    .selectFrom('order_items')
    .select(['order_id', 'product_name', 'metal', 'size_label', 'quantity', 'unit_price_dh', 'position'])
    .where('shop_id', '=', shopId)
    .where('order_id', 'in', orders.map((o) => o.id))
    .orderBy('position')
    .execute();
  return orders.map((o) => ({
    number: o.number,
    status: o.status,
    statusText: ORDER_STATUS_FOR_CUSTOMER[o.status],
    totalDh: Number(o.total_dh),
    deliveryFeeDh: Number(o.delivery_fee_dh),
    cityName: o.city_name,
    courierName: o.courier_name,
    orderedOn: dayIn(o.created_at, options.timeZone),
    changedOn: dayIn(o.updated_at, options.timeZone),
    items: items
      .filter((i) => i.order_id === o.id)
      .map((i) => ({ name: i.product_name, metal: i.metal ? METAL_LABEL[i.metal] : null, size: i.size_label, quantity: i.quantity, unitPriceDh: Number(i.unit_price_dh) })),
  }));
}
