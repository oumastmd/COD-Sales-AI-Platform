import { Injectable } from '@nestjs/common';
import type { Db } from '../../database/database.service.js';
import { matchCity, type CityMatch } from './city-match.js';

export interface DeliveryCity {
  id: string;
  name: string;
  altNames: string[];
  feeDh: number;
  deliveryHours: number;
  served: boolean;
}

@Injectable()
export class DeliveryService {
  /** The delivery table of the shop, in the order the seller set. Read only. */
  async cities(db: Db, shopId: string): Promise<DeliveryCity[]> {
    const rows = await db.selectFrom('cities').selectAll().where('shop_id', '=', shopId).orderBy('sort_order').orderBy('name').orderBy('id').execute();
    return rows.map((c) => ({ id: c.id, name: c.name, altNames: c.alt_names, feeDh: Number(c.fee_dh), deliveryHours: c.delivery_hours, served: c.served }));
  }

  /** The city a customer typed, found in the delivery table. See `matchCity`. */
  async resolveCity(db: Db, shopId: string, text: string): Promise<CityMatch> {
    return matchCity(await this.cities(db, shopId), text);
  }
}
