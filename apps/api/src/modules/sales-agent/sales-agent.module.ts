import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module.js';
import { CatalogModule } from '../catalog/catalog.module.js';
import { DeliveryModule } from '../delivery/delivery.module.js';
import { EscalationsModule } from '../escalations/escalations.module.js';
import { OrdersModule } from '../orders/orders.module.js';
import { SalesContextService } from './context/sales-context.service.js';
import { SummarizeConversationHandler } from './summarize-conversation.handler.js';
import { SalesToolsFactory } from './tools/sales-tools.factory.js';

@Module({
  imports: [AiModule, CatalogModule, DeliveryModule, EscalationsModule, OrdersModule],
  providers: [SalesContextService, SummarizeConversationHandler, SalesToolsFactory],
  exports: [SalesContextService, SummarizeConversationHandler, SalesToolsFactory],
})
export class SalesAgentModule {}
