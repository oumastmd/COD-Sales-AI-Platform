import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module.js';
import { CatalogModule } from '../catalog/catalog.module.js';
import { DeliveryModule } from '../delivery/delivery.module.js';
import { SalesContextService } from './context/sales-context.service.js';
import { SummarizeConversationHandler } from './summarize-conversation.handler.js';

@Module({
  imports: [AiModule, CatalogModule, DeliveryModule],
  providers: [SalesContextService, SummarizeConversationHandler],
  exports: [SalesContextService, SummarizeConversationHandler],
})
export class SalesAgentModule {}
