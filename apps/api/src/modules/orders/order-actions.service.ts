import { sql } from 'kysely';
import { ConflictException, Injectable, Logger, NotFoundException, UnprocessableEntityException } from '@nestjs/common';
import { DatabaseService, type Db } from '../../database/database.service.js';
import type { Metal, OrderStatus } from '../../database/types.js';
import { EventsService } from '../../events/events.service.js';
import { QueueService } from '../../queue/queue.service.js';
import { CatalogService } from '../catalog/catalog.service.js';
import { CUSTOMER_SERVICE_WINDOW_MS, SEND_MESSAGE_QUEUE } from '../outbound/outbound-message.service.js';
import { NOTICE_TEMPLATES, noticeTemplateParams, noticeText, type NoticeKind } from './order-notices.js';
import { OrdersService, type OrderCommand, type OrderSummary } from './orders.service.js';

/** The seller has this long to take a validation back (the app shows 5 seconds; the rest absorbs the network). */
const UNDO_WINDOW_MS = 60_000;

/** The first active courier serving the city, else the last active one (the same rule as the demo). */
export function courierFor(couriers: { id: string; served_cities: string[] }[], cityName: string | null): string | null {
  const wanted = (cityName ?? '').trim().toLowerCase();
  const serving = couriers.find((c) => c.served_cities.some((city) => city.trim().toLowerCase() === wanted));
  return (serving ?? couriers[couriers.length - 1])?.id ?? null;
}

/** `06 61 23 45 67`, `+212661234567`, `212 661...` → `+212661234567`; null when it is not a Moroccan mobile number. */
export function moroccanMobile(input: string): string | null {
  const digits = input.replace(/\D/g, '');
  const local = /^0([67]\d{8})$/.exec(digits)?.[1] ?? /^212([67]\d{8})$/.exec(digits)?.[1];
  return local ? `+212${local}` : null;
}

export interface ManualOrderInput {
  shopId: string;
  customerName: string;
  phone: string;
  city: string;
  productId: string;
  metal: Metal;
}

/**
 * What the seller does to an order from the app, beyond a plain change of status: validating (the customer gets her
 * confirmation and the stock goes down), taking a validation back, choosing a courier along with a status, and entering an
 * order taken by phone. Each is one transaction.
 */
@Injectable()
export class OrderActionsService {
  private readonly logger = new Logger(OrderActionsService.name);

  constructor(
    private readonly database: DatabaseService,
    private readonly orders: OrdersService,
    private readonly catalog: CatalogService,
    private readonly events: EventsService,
    private readonly jobs: QueueService,
  ) {}

  /**
   * « À valider » → « Confirmée », the WhatsApp confirmation (an approved template, always allowed) queued for the customer,
   * the stock of each line taken off, and the line of activity. Validating an order that is already validated changes nothing.
   */
  async validate(command: OrderCommand): Promise<OrderSummary & { confirmationMessageId: string | null }> {
    const result = await this.database.transaction(async (tx) => {
      const current = await tx.selectFrom('orders').selectAll().where('id', '=', command.orderId).where('shop_id', '=', command.shopId).executeTakeFirst();
      if (!current) throw new NotFoundException('order not found');
      if (current.status === 'confirmed' && (await this.lastEvent(tx, current.id))?.kind === 'validated') {
        return { summary: { id: current.id, number: current.number, status: current.status, version: current.version, totalDh: current.total_dh, cityName: current.city_name, createdAt: current.created_at }, messageId: null as string | null, fresh: false };
      }
      const summary = await this.orders.validateOrderIn(tx, command);
      const lines = await tx.selectFrom('order_items').select(['variant_id', 'quantity']).where('order_id', '=', current.id).where('shop_id', '=', command.shopId).execute();
      for (const line of lines) if (line.variant_id) await this.catalog.adjustStock(tx, command.shopId, line.variant_id, -line.quantity);

      // The customer's conversation, if she wrote in (an order entered by hand has none): the confirmation joins it.
      const conversation = await tx
        .selectFrom('conversations')
        .select('id')
        .where('shop_id', '=', command.shopId)
        .where('customer_id', '=', current.customer_id)
        .where('is_sandbox', '=', false)
        .executeTakeFirst();
      const messageId = conversation ? await this.noticeIn(tx, command.shopId, current.id, 'confirmed') : null;
      await tx
        .insertInto('activity_events')
        .values({ shop_id: command.shopId, kind: 'seller_validated', customer_id: current.customer_id, order_id: current.id })
        .execute();
      return { summary, messageId, fresh: true };
    });
    if (result.messageId) await this.jobs.enqueue(SEND_MESSAGE_QUEUE, { messageId: result.messageId });
    if (result.fresh) await this.events.requestDelivery();
    return { ...result.summary, confirmationMessageId: result.messageId };
  }

  /**
   * Takes back a validation made seconds ago: the order waits again, the stock comes back, the line of history and of activity
   * disappear, and the confirmation is withdrawn unless WhatsApp already took it (`confirmationSent`).
   */
  async undoValidation(command: OrderCommand): Promise<OrderSummary & { confirmationSent: boolean }> {
    const result = await this.database.transaction(async (tx) => {
      const order = await tx.selectFrom('orders').selectAll().where('id', '=', command.orderId).where('shop_id', '=', command.shopId).forUpdate().executeTakeFirst();
      if (!order) throw new NotFoundException('order not found');
      if (command.expectedVersion !== undefined && command.expectedVersion !== order.version) throw new ConflictException('the order was changed by someone else');
      const last = await this.lastEvent(tx, order.id);
      if (order.status !== 'confirmed' || last?.kind !== 'validated' || Date.now() - last.created_at.getTime() > UNDO_WINDOW_MS) {
        throw new ConflictException('the validation can no longer be taken back');
      }
      await tx.deleteFrom('order_events').where('id', '=', last.id).execute();
      const updated = await tx.updateTable('orders').set({ status: 'to_validate' }).where('id', '=', order.id).returningAll().executeTakeFirstOrThrow();
      const lines = await tx.selectFrom('order_items').select(['variant_id', 'quantity']).where('order_id', '=', order.id).where('shop_id', '=', command.shopId).execute();
      for (const line of lines) if (line.variant_id) await this.catalog.adjustStock(tx, command.shopId, line.variant_id, line.quantity);
      await tx.deleteFrom('activity_events').where('shop_id', '=', command.shopId).where('order_id', '=', order.id).where('kind', '=', 'seller_validated').execute();

      const confirmation = await tx
        .selectFrom('messages')
        .select(['id', 'wa_message_id'])
        .where('shop_id', '=', command.shopId)
        .where(sql<boolean>`payload ->> 'order_number' = ${String(order.number)} and coalesce(payload ->> 'notice', 'confirmed') = 'confirmed' and sender = 'ai'`)
        .orderBy('created_at', 'desc')
        .executeTakeFirst();
      let confirmationSent = false;
      if (confirmation) {
        if (confirmation.wa_message_id) confirmationSent = true;
        else await tx.deleteFrom('messages').where('id', '=', confirmation.id).execute();
      }
      await this.events.record(tx, { shopId: command.shopId, type: 'OrderValidationUndone', actor: command.actor, subjectType: 'order', subjectId: order.id, payload: { number: order.number } });
      return {
        summary: { id: updated.id, number: updated.number, status: updated.status, version: updated.version, totalDh: updated.total_dh, cityName: updated.city_name, createdAt: updated.created_at },
        confirmationSent,
      };
    });
    await this.events.requestDelivery();
    return { ...result.summary, confirmationSent: result.confirmationSent };
  }

  /**
   * The message the shop writes to the customer when her order moves (confirmed, shipped), in the language and script she writes
   * in. Inside the 24-hour window it is a plain text; outside, only an approved WhatsApp template may be sent (with the order
   * filled in). Returns the id of the stored message, or null when there is nothing to send (no conversation, already sent).
   */
  private async noticeIn(tx: Db, shopId: string, orderId: string, kind: NoticeKind, now = new Date()): Promise<string | null> {
    const order = await tx
      .selectFrom('orders')
      .leftJoin('couriers', (join) => join.onRef('couriers.id', '=', 'orders.courier_id').onRef('couriers.shop_id', '=', 'orders.shop_id'))
      .select(['orders.number', 'orders.total_dh', 'orders.customer_id', 'couriers.name as courier_name'])
      .where('orders.id', '=', orderId)
      .where('orders.shop_id', '=', shopId)
      .executeTakeFirst();
    if (!order) return null;
    const conversation = await tx
      .selectFrom('conversations')
      .select(['id', 'language', 'last_customer_message_at'])
      .where('shop_id', '=', shopId)
      .where('customer_id', '=', order.customer_id)
      .where('is_sandbox', '=', false)
      .executeTakeFirst();
    if (!conversation) return null;
    const already = await tx
      .selectFrom('messages')
      .select('id')
      .where('shop_id', '=', shopId)
      .where('conversation_id', '=', conversation.id)
      .where(sql<boolean>`payload ->> 'order_number' = ${String(order.number)} and payload ->> 'notice' = ${kind}`)
      .executeTakeFirst();
    if (already) return null;

    const notice = { number: order.number, totalDh: Number(order.total_dh), courierName: order.courier_name };
    const open = conversation.last_customer_message_at !== null && now.getTime() - conversation.last_customer_message_at.getTime() < CUSTOMER_SERVICE_WINDOW_MS;
    const template = { ...NOTICE_TEMPLATES[kind], params: noticeTemplateParams(kind, notice) };
    const message = await tx
      .insertInto('messages')
      .values({
        shop_id: shopId,
        conversation_id: conversation.id,
        kind: 'text',
        sender: 'ai',
        // In the window the customer reads this very text; outside, the seller reads it while Meta sends the French template.
        body: noticeText(kind, open ? conversation.language : 'french', notice),
        is_template: !open,
        payload: JSON.stringify({ notice: kind, order_number: order.number, ...(open ? {} : { template }) }),
        why: open
          ? [kind === 'confirmed' ? 'Confirmation envoyée juste après votre validation' : 'Prévenue que sa commande est expédiée', 'Dans sa langue et son écriture']
          : [`Fenêtre de 24 h fermée : modèle WhatsApp « ${template.name} » approuvé par Meta`, 'Envoyé juste après votre action'],
      })
      .returning('id')
      .executeTakeFirstOrThrow();
    return message.id;
  }

  /**
   * A change of status by the seller. Leaving for preparation or shipping without a courier gives the order the one that serves
   * its city, first, and writes that in its history.
   */
  async changeStatus(command: OrderCommand & { to: OrderStatus; note?: string }): Promise<OrderSummary> {
    const summary = await this.moveWithCourier(command);
    // The customer is told once, when her order leaves; a failure to tell her never undoes the seller's change.
    if (command.to === 'shipped') await this.tell(command.shopId, summary.id, 'shipped');
    return summary;
  }

  /** Writes the notice in its own transaction and queues it. Never throws: the order has already moved. */
  private async tell(shopId: string, orderId: string, kind: NoticeKind): Promise<void> {
    try {
      const messageId = await this.database.transaction((tx) => this.noticeIn(tx, shopId, orderId, kind));
      if (messageId) {
        await this.jobs.enqueue(SEND_MESSAGE_QUEUE, { messageId });
        await this.events.requestDelivery();
      }
    } catch (error) {
      this.logger.warn({ orderId, kind, err: error }, 'the notice could not be written');
    }
  }

  private async moveWithCourier(command: OrderCommand & { to: OrderStatus; note?: string }): Promise<OrderSummary> {
    const needsCourier = command.to === 'preparing' || command.to === 'shipped';
    if (needsCourier) {
      const order = await this.database.db.selectFrom('orders').select(['courier_id', 'city_name', 'version']).where('id', '=', command.orderId).where('shop_id', '=', command.shopId).executeTakeFirst();
      if (!order) throw new NotFoundException('order not found');
      if (command.expectedVersion !== undefined && command.expectedVersion !== order.version) throw new ConflictException('the order was changed by someone else');
      if (!order.courier_id) {
        const couriers = await this.database.db.selectFrom('couriers').select(['id', 'served_cities']).where('shop_id', '=', command.shopId).where('active', '=', true).orderBy('sort_order').orderBy('created_at').execute();
        const courierId = courierFor(couriers, order.city_name);
        // The courier is chosen first, so the history reads « courier, then status » and the version the seller saw stays valid.
        if (courierId) await this.orders.assignCourier({ shopId: command.shopId, orderId: command.orderId, actor: command.actor, courierId, expectedVersion: order.version });
        const { expectedVersion: _seen, ...rest } = command;
        return this.orders.changeOrderStatus(rest);
      }
    }
    return this.orders.changeOrderStatus(command);
  }

  /** An order taken by phone or in the shop: the customer is found by her number (or created), the order starts « Confirmée ». */
  async createManual(input: ManualOrderInput): Promise<OrderSummary> {
    const phone = moroccanMobile(input.phone);
    if (!phone) throw new UnprocessableEntityException('the phone number must be a Moroccan mobile number (06 or 07)');
    const result = await this.database.transaction(async (tx) => {
      const variants = await tx
        .selectFrom('variants as v')
        .innerJoin('products as p', (join) => join.onRef('p.id', '=', 'v.product_id').onRef('p.shop_id', '=', 'v.shop_id'))
        .select(['v.id as variant_id', 'v.size_label', 'p.id as product_id', 'p.name', 'p.price_dh', 'p.category'])
        .where('v.shop_id', '=', input.shopId)
        .where('p.id', '=', input.productId)
        .where('v.metal', '=', input.metal)
        .orderBy('v.size_label')
        .execute();
      const variant = variants.find((v) => v.category === 'ring' && v.size_label === '54') ?? variants[0];
      if (!variant) throw new UnprocessableEntityException('this jewel does not exist in this finish');
      const city = await tx.selectFrom('cities').select(['id', 'name', 'fee_dh']).where('shop_id', '=', input.shopId).where((eb) => eb(eb.fn('lower', ['name']), '=', input.city.trim().toLowerCase())).executeTakeFirst();
      const fee = city ? Number(city.fee_dh) : 0;
      const price = Number(variant.price_dh);

      const waId = phone.slice(1);
      let customer = await tx
        .selectFrom('customers')
        .select('id')
        .where('shop_id', '=', input.shopId)
        .where('is_sandbox', '=', false)
        .where((eb) => eb.or([eb('phone', '=', phone), eb('wa_id', '=', waId)]))
        .executeTakeFirst();
      if (!customer) {
        customer = await tx
          .insertInto('customers')
          .values({ shop_id: input.shopId, name: input.customerName.trim(), phone, wa_id: waId, city: input.city.trim(), avatar_hue: 2 })
          .returning('id')
          .executeTakeFirstOrThrow();
      }
      const order = await tx
        .insertInto('orders')
        .values({
          shop_id: input.shopId,
          customer_id: customer.id,
          status: 'confirmed',
          recipient_name: input.customerName.trim(),
          recipient_phone: phone,
          city_id: city?.id ?? null,
          city_name: city?.name ?? input.city.trim(),
          subtotal_dh: String(price),
          delivery_fee_dh: String(fee),
          total_dh: String(price + fee),
        } as never)
        .returningAll()
        .executeTakeFirstOrThrow();
      await tx
        .insertInto('order_items')
        .values({
          shop_id: input.shopId,
          order_id: order.id,
          position: 0,
          variant_id: variant.variant_id,
          product_id: variant.product_id,
          product_name: variant.name,
          metal: input.metal,
          size_label: variant.size_label,
          quantity: 1,
          unit_price_dh: String(price),
        })
        .execute();
      await tx.insertInto('order_events').values({ shop_id: input.shopId, order_id: order.id, actor: 'seller', kind: 'created_manually' }).execute();
      await this.catalog.adjustStock(tx, input.shopId, variant.variant_id, -1);
      await this.events.record(tx, { shopId: input.shopId, type: 'OrderCreated', actor: 'seller', subjectType: 'order', subjectId: order.id, payload: { number: order.number, manual: true } });
      return { id: order.id, number: order.number, status: order.status, version: order.version, totalDh: order.total_dh, cityName: order.city_name, createdAt: order.created_at };
    });
    await this.events.requestDelivery();
    return result;
  }

  private lastEvent(tx: Db, orderId: string) {
    return tx.selectFrom('order_events').select(['id', 'kind', 'created_at']).where('order_id', '=', orderId).orderBy('created_at', 'desc').orderBy('seq', 'desc').executeTakeFirst();
  }
}
