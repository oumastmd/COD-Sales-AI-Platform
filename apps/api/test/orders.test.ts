import { Test } from '@nestjs/testing';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { AppModule } from '../src/app.module.js';
import { DatabaseService } from '../src/database/database.service.js';
import { OrdersService } from '../src/modules/orders/orders.service.js';
import { useTestEnv } from './support/env.js';

describe('OrdersService (local database, demo data)', () => {
  let database: DatabaseService;
  let orders: OrdersService;
  let close: () => Promise<void>;

  beforeAll(async () => {
    useTestEnv();
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).compile();
    database = moduleRef.get(DatabaseService);
    orders = moduleRef.get(OrdersService);
    close = () => moduleRef.close();
  });
  afterAll(() => close());

  it('reads the 30 orders of the demo shop, newest first', async () => {
    const shop = await database.db.selectFrom('shops').select('id').where('name', '=', 'COD Agent').executeTakeFirstOrThrow();
    const list = await orders.list(shop.id);
    expect(list).toHaveLength(30);
    expect(list[0]?.number).toBeGreaterThan(list[29]?.number ?? Infinity);
    expect(list.every((order) => order.version === 1)).toBe(true);
  });

  it('returns nothing for another shop', async () => {
    expect(await orders.list('00000000-0000-4000-8000-000000000000')).toEqual([]);
  });
});
