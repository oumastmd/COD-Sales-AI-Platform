import { ConflictException, NotFoundException, UnprocessableEntityException } from '@nestjs/common';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { InvalidOrderTransitionError, OrdersService } from '../src/modules/orders/orders.service.js';
import { startBackend } from './support/app.js';

describe('order commands (local database)', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let orders: OrdersService;

  beforeAll(async () => {
    backend = await startBackend();
    orders = backend.get(OrdersService);
  });
  afterAll(() => backend.stop());

  const history = (orderId: string) => backend.database.db.selectFrom('order_events').selectAll().where('order_id', '=', orderId).orderBy('seq').execute();
  const events = (orderId: string) => backend.database.db.selectFrom('domain_events').selectAll().where('subject_id', '=', orderId).orderBy('seq').execute();
  const command = (orderId: string) => ({ shopId: backend.shop.shopId, orderId, actor: 'seller' as const });

  it('refuses a forbidden change and writes nothing', async () => {
    const orderId = await backend.shop.order('new');
    await expect(orders.changeOrderStatus({ ...command(orderId), to: 'shipped' })).rejects.toBeInstanceOf(InvalidOrderTransitionError);
    expect(await history(orderId)).toHaveLength(0);
    expect(await events(orderId)).toHaveLength(0);
    const [row] = await orders.list(backend.shop.shopId).then((list) => list.filter((o) => o.id === orderId));
    expect(row).toMatchObject({ status: 'new', version: 1 });
  });

  it('applies an allowed change with its history line and its event, in one go', async () => {
    const orderId = await backend.shop.order('confirmed');
    const result = await orders.changeOrderStatus({ ...command(orderId), to: 'preparing' });
    expect(result).toMatchObject({ status: 'preparing', version: 2 });
    expect(await history(orderId)).toMatchObject([{ kind: 'status_changed', actor: 'seller', from_status: 'confirmed', to_status: 'preparing' }]);
    expect(await events(orderId)).toMatchObject([
      { type: 'OrderStatusChanged', actor: 'seller', subject_type: 'order', payload: { from: 'confirmed', to: 'preparing', version: 2 } },
    ]);
  });

  it('writes the agent as « ai » in the history and as itself in the event', async () => {
    const orderId = await backend.shop.order('new');
    await orders.changeOrderStatus({ ...command(orderId), actor: 'sales_agent', to: 'to_validate' });
    expect(await history(orderId)).toMatchObject([{ actor: 'ai' }]);
    expect(await events(orderId)).toMatchObject([{ actor: 'sales_agent' }]);
  });

  it('validates an order only from « À valider »', async () => {
    const waiting = await backend.shop.order('to_validate');
    expect(await orders.validateOrder(command(waiting))).toMatchObject({ status: 'confirmed' });
    expect(await history(waiting)).toMatchObject([{ kind: 'validated', from_status: 'to_validate', to_status: 'confirmed' }]);
    expect((await events(waiting)).map((e) => e.type)).toEqual(['OrderStatusChanged', 'OrderValidated']);

    const confirmed = await backend.shop.order('confirmed');
    await expect(orders.validateOrder(command(confirmed))).rejects.toBeInstanceOf(InvalidOrderTransitionError);
  });

  it('cancels with a reason kept on the order and in its history', async () => {
    const orderId = await backend.shop.order('confirmed');
    await orders.cancelOrder({ ...command(orderId), reason: 'Cliente injoignable' });
    expect(await history(orderId)).toMatchObject([{ to_status: 'cancelled', note: 'Cliente injoignable' }]);
    const row = await backend.database.db.selectFrom('orders').select('note').where('id', '=', orderId).executeTakeFirstOrThrow();
    expect(row.note).toBe('Cliente injoignable');
  });

  it('refuses a change made from an old version', async () => {
    const orderId = await backend.shop.order('to_validate');
    await expect(orders.changeOrderStatus({ ...command(orderId), to: 'confirmed', expectedVersion: 7 })).rejects.toBeInstanceOf(ConflictException);
    await expect(orders.changeOrderStatus({ ...command(orderId), to: 'confirmed', expectedVersion: 1 })).resolves.toMatchObject({ version: 2 });
  });

  it('lets only one of two simultaneous changes succeed', async () => {
    const orderId = await backend.shop.order('confirmed');
    const attempts = await Promise.allSettled([
      orders.changeOrderStatus({ ...command(orderId), to: 'preparing', expectedVersion: 1 }),
      orders.changeOrderStatus({ ...command(orderId), to: 'postponed', expectedVersion: 1 }),
    ]);
    expect(attempts.filter((a) => a.status === 'fulfilled')).toHaveLength(1);
    expect(attempts.filter((a) => a.status === 'rejected')).toHaveLength(1);
    expect(await history(orderId)).toHaveLength(1);
    expect(await events(orderId)).toHaveLength(1);
  });

  it('assigns a courier without changing the status, once', async () => {
    const orderId = await backend.shop.order('preparing');
    const result = await orders.assignCourier({ ...command(orderId), courierId: backend.shop.courierId });
    expect(result).toMatchObject({ status: 'preparing', version: 2 });
    expect(await history(orderId)).toMatchObject([{ kind: 'courier_assigned', courier_id: backend.shop.courierId }]);
    await orders.assignCourier({ ...command(orderId), courierId: backend.shop.courierId });
    expect(await history(orderId)).toHaveLength(1);
  });

  it('does not see an order of another shop, nor a foreign courier', async () => {
    const orderId = await backend.shop.order('to_validate');
    const other = '00000000-0000-4000-8000-0000000000aa';
    await expect(orders.validateOrder({ shopId: other, orderId, actor: 'seller' })).rejects.toBeInstanceOf(NotFoundException);
    await expect(orders.assignCourier({ ...command(orderId), courierId: other })).rejects.toBeInstanceOf(NotFoundException);
  });

  it('refuses to leave « Nouvelle » without a delivery city', async () => {
    const row = await backend.database.db
      .insertInto('orders')
      .values({ shop_id: backend.shop.shopId, customer_id: backend.shop.customerId, number: 5000, subtotal_dh: '100', total_dh: '100' })
      .returning('id')
      .executeTakeFirstOrThrow();
    await expect(orders.changeOrderStatus({ ...command(row.id), to: 'to_validate' })).rejects.toBeInstanceOf(UnprocessableEntityException);
  });
});
