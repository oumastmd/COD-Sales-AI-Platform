import { Injectable } from '@nestjs/common';
import { DatabaseService, type Db } from '../../database/database.service.js';
import type { OrderStatus } from '../../database/types.js';
import { EventsService } from '../../events/events.service.js';
import { CatalogService, type ShopCatalog } from '../catalog/catalog.service.js';
import { concessionFor } from '../catalog/concession.js';
import { priceOrder, type PricingLineInput, type PricingResult } from '../catalog/pricing.js';
import { packRef, variantRef } from '../catalog/refs.js';
import { DeliveryService, type DeliveryCity } from '../delivery/delivery.service.js';
import { OrdersService } from './orders.service.js';

/** The fields the agent may set; every one is validated before it gets here. */
export interface DraftChanges {
  /** The whole list of articles: it replaces the previous one. */
  items?: PricingLineInput[];
  recipientName?: string;
  /** E.164 (`+212661248810`). */
  recipientPhone?: string;
  address?: string;
  /** A city of the delivery table. */
  city?: DeliveryCity;
}

export interface DraftOrder {
  id: string;
  number: number;
  status: OrderStatus;
  recipientName: string | null;
  recipientPhone: string | null;
  address: string | null;
  cityName: string | null;
  items: { ref: string; name: string; metal: string | null; sizeLabel: string | null; quantity: number; unitPriceDh: number }[];
  subtotalDh: number;
  discountDh: number;
  /** The running offer behind the discount, if any (otherwise the discount was negotiated). */
  offerId: string | null;
  deliveryFeeDh: number;
  totalDh: number;
  /** What is still missing before the customer can be asked to confirm. */
  missing: ('items' | 'name' | 'phone' | 'city' | 'address')[];
}

export type DraftError =
  | { ok: false; error: 'no_conversation' }
  /** The order already left « Nouvelle »: the seller has it. */
  | { ok: false; error: 'order_locked'; status: OrderStatus }
  | { ok: false; error: 'unknown_ref' | 'bad_quantity' | 'empty_order'; ref?: string }
  | { ok: false; error: 'out_of_stock'; ref: string; available: number };

export type SubmitError =
  | { ok: false; error: 'no_draft' }
  | { ok: false; error: 'incomplete'; missing: DraftOrder['missing'] }
  /** The summary was not sent, or changed since, or the customer has not answered it yet. */
  | { ok: false; error: 'not_confirmed'; reason: 'no_recap' | 'recap_outdated' | 'no_answer' };

export interface RecapPayload {
  lines: { label: string; amount: string }[];
  total: string;
  address: string;
  question: string;
  /** Not shown: the order and amount the summary was written for, to know later that nothing changed. */
  order_id: string;
  total_dh: number;
  note?: string;
}

const dh = (value: number): string => `${Number.isInteger(value) ? value : value.toFixed(2)} DH`;
const METAL: Record<string, string> = { gold: 'Doré', silver: 'Argenté', rose: 'Or rose' };

/**
 * The commands the sales agent uses on orders: taking an order from « Nouvelle » (a draft the customer completes in the
 * conversation) to « À valider ». Totals are always recomputed here from the catalog, never taken from the agent.
 */
@Injectable()
export class OrderDraftService {
  constructor(
    private readonly database: DatabaseService,
    private readonly events: EventsService,
    private readonly orders: OrdersService,
    private readonly catalogs: CatalogService,
    private readonly delivery: DeliveryService,
  ) {}

  /** Creates the order of the conversation or completes it. `today` is the shop's local date (running offers). */
  async upsertDraft(shopId: string, conversationId: string, changes: DraftChanges, today: string): Promise<({ ok: true; order: DraftOrder } | DraftError)> {
    const result = await this.database.transaction(async (tx) => {
      const conversation = await tx
        .selectFrom('conversations')
        .select(['customer_id', 'active_order_id', 'ad_id', 'is_sandbox'])
        .where('id', '=', conversationId)
        .where('shop_id', '=', shopId)
        .forUpdate()
        .executeTakeFirst();
      if (!conversation) return { ok: false, error: 'no_conversation' } as DraftError;

      let order = conversation.active_order_id
        ? await tx.selectFrom('orders').selectAll().where('id', '=', conversation.active_order_id).where('shop_id', '=', shopId).executeTakeFirst()
        : undefined;
      // A finished order (delivered, cancelled...) does not block a new one; one the seller is handling does.
      if (order && !['new', 'delivered', 'paid', 'cancelled', 'returned', 'duplicate'].includes(order.status)) return { ok: false, error: 'order_locked', status: order.status } as DraftError;
      if (order && order.status !== 'new') order = undefined;

      const catalog = await this.catalogs.catalogFor(tx, shopId, today);
      if (changes.items) {
        const priced = priceOrder(catalog, changes.items, null);
        if (!priced.ok) return priced as DraftError;
        for (const line of priced.lines) {
          if (line.kind !== 'variant') continue;
          const stock = catalog.products.flatMap((p) => p.variants).find((v) => v.id === line.variantId)?.stock ?? 0;
          if (stock < line.quantity) return { ok: false, error: 'out_of_stock', ref: line.ref, available: stock } as DraftError;
        }
      }

      let created = false;
      if (!order) {
        order = await tx
          .insertInto('orders')
          .values({ shop_id: shopId, number: undefined as unknown as number /* given by the database trigger */, customer_id: conversation.customer_id, ad_id: conversation.ad_id, subtotal_dh: '0', total_dh: '0', is_sandbox: conversation.is_sandbox })
          .returningAll()
          .executeTakeFirstOrThrow();
        created = true;
        await tx.insertInto('order_events').values({ shop_id: shopId, order_id: order.id, actor: 'ai', kind: 'created' }).execute();
        await this.events.record(tx, { shopId, type: 'OrderCreated', actor: 'sales_agent', subjectType: 'order', subjectId: order.id, payload: { number: order.number } });
        await tx.updateTable('conversations').set({ active_order_id: order.id }).where('id', '=', conversationId).where('shop_id', '=', shopId).execute();
      }

      if (changes.items) {
        const priced = priceOrder(catalog, changes.items, null) as Extract<PricingResult, { ok: true }>;
        await tx.deleteFrom('order_items').where('order_id', '=', order.id).where('shop_id', '=', shopId).execute();
        await tx
          .insertInto('order_items')
          .values(
            priced.lines.map((line, position) => ({
              shop_id: shopId,
              order_id: order.id,
              position,
              variant_id: line.variantId,
              pack_id: line.packId,
              product_id: line.productId,
              product_name: line.name,
              metal: line.metal,
              size_label: line.sizeLabel,
              quantity: line.quantity,
              unit_price_dh: String(line.unitPriceDh),
            })),
          )
          .execute();
      }

      const items = await this.itemsOf(tx, shopId, order.id);
      const city = changes.city ?? (order.city_id ? (await this.delivery.cities(tx, shopId)).find((c) => c.id === order?.city_id) ?? null : null);
      const concession = await concessionFor(tx, shopId, conversationId);
      const priced = items.length > 0 ? priceOrder(catalog, items.map((i) => ({ ref: i.ref, quantity: i.quantity })), city, concession) : null;
      const money = priced && priced.ok ? priced : null;

      // The customer's own record learns her city and number (the lists and the order screens show them from there).
      if (changes.city || changes.recipientPhone) {
        await tx
          .updateTable('customers')
          .set({ ...(changes.city ? { city: changes.city.name } : {}), ...(changes.recipientPhone ? { phone: changes.recipientPhone } : {}) })
          .where('id', '=', conversation.customer_id)
          .where('shop_id', '=', shopId)
          .execute();
      }

      const update = await tx
        .updateTable('orders')
        .set({
          ...(changes.recipientName !== undefined ? { recipient_name: changes.recipientName } : {}),
          ...(changes.recipientPhone !== undefined ? { recipient_phone: changes.recipientPhone } : {}),
          ...(changes.address !== undefined ? { address: changes.address } : {}),
          ...(changes.city ? { city_id: changes.city.id, city_name: changes.city.name } : {}),
          subtotal_dh: String(money?.subtotalDh ?? 0),
          discount_dh: String(money?.discountDh ?? 0),
          offer_id: money?.offer?.id ?? null,
          delivery_fee_dh: String(money?.deliveryFeeDh ?? 0),
          total_dh: String(money ? (money.totalDh ?? money.subtotalDh - money.discountDh) : 0),
        })
        .where('id', '=', order.id)
        .where('version', '=', order.version)
        .returningAll()
        .executeTakeFirst();
      if (!update) throw new Error('the order was changed while the agent was writing it');
      return { ok: true, order: this.draftOf(update, items), created } as const;
    });
    if (result.ok && result.created) await this.events.requestDelivery();
    return result.ok ? { ok: true, order: result.order } : result;
  }

  /** The order of the conversation while it is still a draft. */
  async currentDraft(db: Db, shopId: string, conversationId: string): Promise<DraftOrder | null> {
    const conversation = await db.selectFrom('conversations').select('active_order_id').where('id', '=', conversationId).where('shop_id', '=', shopId).executeTakeFirst();
    if (!conversation?.active_order_id) return null;
    const order = await db.selectFrom('orders').selectAll().where('id', '=', conversation.active_order_id).where('shop_id', '=', shopId).executeTakeFirst();
    if (!order || order.status !== 'new') return null;
    return this.draftOf(order, await this.itemsOf(db, shopId, order.id));
  }

  /**
   * The summary the customer is asked to confirm, written from the order as it is now. `question` is the agent's own words
   * (« Wach nconfirmi lik ? ») in the customer's language: it carries no figure.
   */
  async recapFor(db: Db, draft: DraftOrder, question: string, shopId: string): Promise<RecapPayload> {
    const settings = await db.selectFrom('shop_settings').select('parcel_opening_allowed').where('shop_id', '=', shopId).executeTakeFirstOrThrow();
    const city = draft.cityName ? (await this.delivery.cities(db, shopId)).find((c) => c.name === draft.cityName) : undefined;
    const lines = draft.items.map((i) => ({
      label: `${i.quantity > 1 ? `${i.quantity} × ` : ''}${i.name}${i.metal ? ` · ${i.metal}` : ''}${i.sizeLabel ? ` · taille ${i.sizeLabel}` : ''}`,
      amount: dh(i.unitPriceDh * i.quantity),
    }));
    if (draft.discountDh > 0) lines.push({ label: draft.offerId ? 'Offre' : 'Remise', amount: `−${dh(draft.discountDh)}` });
    lines.push({ label: `Livraison ${draft.cityName ?? ''}${city ? ` · ${city.deliveryHours} h` : ''}`, amount: draft.deliveryFeeDh === 0 ? 'Offerte' : dh(draft.deliveryFeeDh) });
    return {
      lines,
      total: dh(draft.totalDh),
      address: [draft.recipientName, draft.address, draft.cityName, draft.recipientPhone].filter(Boolean).join(' · '),
      question,
      order_id: draft.id,
      total_dh: draft.totalDh,
      ...(settings.parcel_opening_allowed ? { note: 'Ouverture du colis autorisée' } : {}),
    };
  }

  /**
   * « Nouvelle » → « À valider », after the customer's yes: the draft is complete, its summary was sent unchanged, and the
   * customer wrote after it. Whether that message is a yes is the agent's judgment; that there is one is checked here.
   */
  async submitForValidation(shopId: string, conversationId: string): Promise<{ ok: true; order: DraftOrder } | SubmitError> {
    const result = await this.database.transaction(async (tx) => {
      const draft = await this.currentDraft(tx, shopId, conversationId);
      if (!draft) return { ok: false, error: 'no_draft' } as SubmitError;
      if (draft.missing.length > 0) return { ok: false, error: 'incomplete', missing: draft.missing } as SubmitError;

      const recap = await tx
        .selectFrom('messages')
        .select(['created_at', 'seq', 'payload'])
        .where('conversation_id', '=', conversationId)
        .where('shop_id', '=', shopId)
        .where('kind', '=', 'recap')
        .orderBy('created_at', 'desc')
        .orderBy('seq', 'desc')
        .limit(1)
        .executeTakeFirst();
      const payload = recap?.payload as Partial<RecapPayload> | undefined;
      if (!recap || payload?.order_id !== draft.id) return { ok: false, error: 'not_confirmed', reason: 'no_recap' } as SubmitError;
      if (payload.total_dh !== draft.totalDh) return { ok: false, error: 'not_confirmed', reason: 'recap_outdated' } as SubmitError;
      const answer = await tx
        .selectFrom('messages')
        .select('id')
        .where('conversation_id', '=', conversationId)
        .where('shop_id', '=', shopId)
        .where('sender', '=', 'customer')
        .where((eb) => eb.or([eb('created_at', '>', recap.created_at), eb.and([eb('created_at', '=', recap.created_at), eb('seq', '>', recap.seq)])]))
        .limit(1)
        .executeTakeFirst();
      if (!answer) return { ok: false, error: 'not_confirmed', reason: 'no_answer' } as SubmitError;

      await this.orders.changeOrderStatusIn(tx, { shopId, orderId: draft.id, actor: 'sales_agent', to: 'to_validate' });
      await tx
        .insertInto('messages')
        .values({ shop_id: shopId, conversation_id: conversationId, kind: 'system', sender: 'system', system_event: 'order_created', payload: JSON.stringify({ order_number: draft.number, order_id: draft.id }) })
        .execute();
      return { ok: true, order: { ...draft, status: 'to_validate' as const } } as const;
    });
    if (result.ok) await this.events.requestDelivery();
    return result;
  }

  private async itemsOf(db: Db, shopId: string, orderId: string): Promise<DraftOrder['items']> {
    const rows = await db.selectFrom('order_items').selectAll().where('order_id', '=', orderId).where('shop_id', '=', shopId).orderBy('position').orderBy('created_at').execute();
    return rows.map((row) => ({
      ref: row.variant_id ? variantRef(row.variant_id) : row.pack_id ? packRef(row.pack_id) : '',
      name: row.product_name,
      metal: row.metal ? (METAL[row.metal] ?? row.metal) : null,
      sizeLabel: row.size_label,
      quantity: row.quantity,
      unitPriceDh: Number(row.unit_price_dh),
    }));
  }

  private draftOf(
    order: { id: string; number: number; status: OrderStatus; recipient_name: string | null; recipient_phone: string | null; address: string | null; city_name: string | null; subtotal_dh: string; discount_dh: string; offer_id: string | null; delivery_fee_dh: string; total_dh: string },
    items: DraftOrder['items'],
  ): DraftOrder {
    const missing: DraftOrder['missing'] = [];
    if (items.length === 0) missing.push('items');
    if (!order.recipient_name) missing.push('name');
    if (!order.recipient_phone) missing.push('phone');
    if (!order.city_name) missing.push('city');
    if (!order.address) missing.push('address');
    return {
      id: order.id,
      number: order.number,
      status: order.status,
      recipientName: order.recipient_name,
      recipientPhone: order.recipient_phone,
      address: order.address,
      cityName: order.city_name,
      items,
      subtotalDh: Number(order.subtotal_dh),
      discountDh: Number(order.discount_dh),
      offerId: order.offer_id,
      deliveryFeeDh: Number(order.delivery_fee_dh),
      totalDh: Number(order.total_dh),
      missing,
    };
  }
}

export type { ShopCatalog };
