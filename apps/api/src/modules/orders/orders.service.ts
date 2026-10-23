import { Injectable } from '@nestjs/common';
import { DatabaseService } from '../../database/database.service.js';
import type { OrderStatus } from '../../database/types.js';

export interface OrderSummary {
  id: string;
  number: number;
  status: OrderStatus;
  version: number;
  totalDh: string;
  cityName: string | null;
  createdAt: Date;
}

@Injectable()
export class OrdersService {
  constructor(private readonly database: DatabaseService) {}

  /** The orders of a shop, newest first. */
  async list(shopId: string): Promise<OrderSummary[]> {
    const rows = await this.database.db
      .selectFrom('orders')
      .select(['id', 'number', 'status', 'version', 'total_dh', 'city_name', 'created_at'])
      .where('shop_id', '=', shopId)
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
}
