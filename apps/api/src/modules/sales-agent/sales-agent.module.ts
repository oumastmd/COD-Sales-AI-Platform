import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module.js';
import { CatalogModule } from '../catalog/catalog.module.js';
import { DeliveryModule } from '../delivery/delivery.module.js';
import { EscalationsModule } from '../escalations/escalations.module.js';
import { GraphModule } from '../whatsapp/graph.module.js';
import { KnowledgeModule } from '../knowledge/knowledge.module.js';
import { OrdersModule } from '../orders/orders.module.js';
import { AgentDeliveryService } from './agent-delivery.service.js';
import { AgentTurnHandler, AgentTurnTrigger } from './agent-turn.handler.js';
import { SalesAgentService } from './sales-agent.service.js';
import { SalesContextService } from './context/sales-context.service.js';
import { SummarizeConversationHandler } from './summarize-conversation.handler.js';
import { SalesToolsFactory } from './tools/sales-tools.factory.js';

@Module({
  imports: [AiModule, CatalogModule, DeliveryModule, EscalationsModule, GraphModule, KnowledgeModule, OrdersModule],
  providers: [SalesContextService, SummarizeConversationHandler, SalesToolsFactory, SalesAgentService, AgentDeliveryService, AgentTurnHandler, AgentTurnTrigger],
  exports: [SalesContextService, SummarizeConversationHandler, SalesToolsFactory, SalesAgentService],
})
export class SalesAgentModule {}
