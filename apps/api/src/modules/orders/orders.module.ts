import { Module } from '@nestjs/common';
import { CatalogModule } from '../catalog/catalog.module.js';
import { DeliveryModule } from '../delivery/delivery.module.js';
import { OrderDraftService } from './order-draft.service.js';
import { OrdersController } from './orders.controller.js';
import { OrdersService } from './orders.service.js';

@Module({ imports: [CatalogModule, DeliveryModule], controllers: [OrdersController], providers: [OrdersService, OrderDraftService], exports: [OrdersService, OrderDraftService] })
export class OrdersModule {}
