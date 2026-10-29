import { Injectable } from '@nestjs/common';
import type { ToolSet } from 'ai';
import { DatabaseService } from '../../../database/database.service.js';
import { CatalogService } from '../../catalog/catalog.service.js';
import { DeliveryService } from '../../delivery/delivery.service.js';
import { EscalationsService } from '../../escalations/escalations.service.js';
import { OrderDraftService } from '../../orders/order-draft.service.js';
import { buildTools } from './index.js';
import type { TurnState } from './turn-state.js';

/** Builds the tools of a turn on top of the modules' commands. */
@Injectable()
export class SalesToolsFactory {
  constructor(
    private readonly database: DatabaseService,
    private readonly catalogs: CatalogService,
    private readonly delivery: DeliveryService,
    private readonly orders: OrderDraftService,
    private readonly escalations: EscalationsService,
  ) {}

  /** What the server needs to answer a tap by itself (a menu, its photos). */
  get menuDeps() {
    return { database: this.database, catalogs: this.catalogs };
  }

  forTurn(state: TurnState): ToolSet {
    return buildTools({ database: this.database, catalogs: this.catalogs, delivery: this.delivery, orders: this.orders, escalations: this.escalations }, state);
  }
}
