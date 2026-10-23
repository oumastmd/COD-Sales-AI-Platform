import { ConflictException, Injectable, NotFoundException, UnprocessableEntityException } from '@nestjs/common';
import { DatabaseService, type Db } from '../../database/database.service.js';
import type { EventActor, OrderActor, OrderEventKind, OrderStatus } from '../../database/types.js';
import { EventsService } from '../../events/events.service.js';
import { canTransition } from './order-state-machine.js';

export interface OrderSummary {
  id: string;
  number: number;
  status: OrderStatus;
  version: number;
  totalDh: string;
  cityName: string | null;
  createdAt: Date;
}

/** Who asks, and the version of the order they saw (a change from an older version is refused). */
export interface OrderCommand {
  shopId: string;
  orderId: string;
  actor: EventActor;
  expectedVersion?: number;
}

export class InvalidOrderTransitionError extends UnprocessableEntityException {
  constructor(from: OrderStatus, to: OrderStatus) {
    super(`an order cannot go from ${from} to ${to}`);
  }
}

// The history of an order names its actor with another vocabulary than the events.
const ORDER_ACTOR: Record<EventActor, OrderActor> = {
  seller: 'seller',
  sales_agent: 'ai',
  supervisor: 'ai',
  system: 'system',
  customer: 'customer',
};

/**
 * The commands on orders: the only way to change one. Each runs in a single transaction that checks the state machine and the
 * version, changes the order, writes its history line (`order_events`) and records the domain event (outbox).
 */
@Injectable()
export class OrdersService {
  constructor(
    private readonly database: DatabaseService,
    private readonly events: EventsService,
  ) {}

  /** The orders of a shop, newest first. */
  async list(shopId: string): Promise<OrderSummary[]> {
    const rows = await this.database.db
      .selectFrom('orders')
      .select(['id', 'number', 'status', 'version', 'total_dh', 'city_name', 'created_at'])
      .where('shop_id', '=', shopId)
      .where('is_sandbox', '=', false)
      .orderBy('created_at', 'desc')
      .orderBy('number', 'desc')
      .execute();
    return rows.map((row) => ({
      id: row.id,
      number: row.number,
      status: row.status,
      version: row.version,
      totalDh: row.total_dh,
      cityName: row.city_name,
      createdAt: row.created_at,
    }));
  }

  /** The shop of an order, to check access before acting on it. Null when it does not exist. */
  async shopOf(orderId: string): Promise<string | null> {
    const row = await this.database.db.selectFrom('orders').select('shop_id').where('id', '=', orderId).executeTakeFirst();
    return row?.shop_id ?? null;
  }

  changeOrderStatus(command: OrderCommand & { to: OrderStatus; note?: string }): Promise<OrderSummary> {
    return this.committed(this.database.transaction((tx) => this.moveStatus(tx, command, command.to, 'status_changed')));
  }

  /** « À valider » → « Confirmée »: the seller's one-gesture validation. */
  validateOrder(command: OrderCommand): Promise<OrderSummary> {
    return this.committed(this.database.transaction((tx) => this.validateOrderIn(tx, command)));
  }

  /** The same validation inside a transaction of the caller, who then calls `events.requestDelivery()` after the commit. */
  async validateOrderIn(tx: Db, command: OrderCommand): Promise<OrderSummary> {
    const order = await this.moveStatus(tx, command, 'confirmed', 'validated', 'to_validate');
    await this.events.record(tx, {
      shopId: command.shopId,
      type: 'OrderValidated',
      actor: command.actor,
      subjectType: 'order',
      subjectId: command.orderId,
      payload: { number: order.number },
    });
    return order;
  }

  /** Cancels an order with a reason (kept on the order and in its history). */
  cancelOrder(command: OrderCommand & { reason: string }): Promise<OrderSummary> {
    return this.changeOrderStatus({ ...command, to: 'cancelled', note: command.reason });
  }

  /** Chooses the courier of an order. Does not change its status. */
  assignCourier(command: OrderCommand & { courierId: string }): Promise<OrderSummary> {
    return this.committed(this.database.transaction(async (tx) => {
      const order = await this.load(tx, command);
      if (order.courier_id === command.courierId) return summary(order);
      const courier = await tx
        .selectFrom('couriers')
        .select('id')
        .where('id', '=', command.courierId)
        .where('shop_id', '=', command.shopId)
        .executeTakeFirst();
      if (!courier) throw new NotFoundException('courier not found');
      const updated = await this.update(tx, order, { courier_id: command.courierId });
      await tx
        .insertInto('order_events')
        .values({
          shop_id: command.shopId,
          order_id: order.id,
          actor: ORDER_ACTOR[command.actor],
          kind: 'courier_assigned',
          courier_id: command.courierId,
        })
        .execute();
      await this.events.record(tx, {
        shopId: command.shopId,
        type: 'OrderCourierAssigned',
        actor: command.actor,
        subjectType: 'order',
        subjectId: order.id,
        payload: { number: order.number, courierId: command.courierId },
      });
      return summary(updated);
    }));
  }

  /** The same change of status inside a transaction of the caller, who then calls `events.requestDelivery()` after the commit. */
  changeOrderStatusIn(tx: Db, command: OrderCommand & { to: OrderStatus; note?: string }): Promise<OrderSummary> {
    return this.moveStatus(tx, command, command.to, 'status_changed');
  }

  /** Once the transaction has committed, ask for the events it recorded to be delivered. */
  private async committed<T>(transaction: Promise<T>): Promise<T> {
    const result = await transaction;
    await this.events.requestDelivery();
    return result;
  }

  private async moveStatus(
    tx: Db,
    command: OrderCommand & { note?: string },
    to: OrderStatus,
    kind: OrderEventKind,
    requiredFrom?: OrderStatus,
  ): Promise<OrderSummary> {
    const order = await this.load(tx, command);
    const from = order.status;
    if (!canTransition(from, to) || (requiredFrom !== undefined && from !== requiredFrom)) throw new InvalidOrderTransitionError(from, to);
    const updated = await this.update(tx, order, { status: to, ...(command.note ? { note: command.note } : {}) });
    await tx
      .insertInto('order_events')
      .values({
        shop_id: command.shopId,
        order_id: order.id,
        actor: ORDER_ACTOR[command.actor],
        kind,
        from_status: from,
        to_status: to,
        note: command.note ?? null,
      })
      .execute();
    await this.events.record(tx, {
      shopId: command.shopId,
      type: 'OrderStatusChanged',
      actor: command.actor,
      subjectType: 'order',
      subjectId: order.id,
      payload: { number: order.number, from, to, version: updated.version },
    });
    return summary(updated);
  }

  private async load(tx: Db, command: OrderCommand) {
    const order = await tx
      .selectFrom('orders')
      .selectAll()
      .where('id', '=', command.orderId)
      .where('shop_id', '=', command.shopId)
      .executeTakeFirst();
    if (!order) throw new NotFoundException('order not found');
    if (command.expectedVersion !== undefined && command.expectedVersion !== order.version) {
      throw new ConflictException('the order was changed by someone else');
    }
    return order;
  }

  /** Updates the order only if nobody changed it since it was read (the version is bumped by a trigger). */
  private async update(tx: Db, order: { id: string; version: number }, changes: { status?: OrderStatus; note?: string; courier_id?: string }) {
    try {
      const row = await tx
        .updateTable('orders')
        .set(changes)
        .where('id', '=', order.id)
        .where('version', '=', order.version)
        .returningAll()
        .executeTakeFirst();
      if (!row) throw new ConflictException('the order was changed by someone else');
      return row;
    } catch (error) {
      // 23514: a rule of the database (for instance, an order leaving « Nouvelle » must know its delivery city).
      if (typeof error === 'object' && error !== null && 'code' in error && error.code === '23514') {
        throw new UnprocessableEntityException('the order is incomplete for this change');
      }
      throw error;
    }
  }
}

function summary(row: { id: string; number: number; status: OrderStatus; version: number; total_dh: string; city_name: string | null; created_at: Date }): OrderSummary {
  return {
    id: row.id,
    number: row.number,
    status: row.status,
    version: row.version,
    totalDh: row.total_dh,
    cityName: row.city_name,
    createdAt: row.created_at,
  };
}
