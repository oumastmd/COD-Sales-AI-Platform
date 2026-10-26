import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module.js';
import { CatalogModule } from '../catalog/catalog.module.js';
import { DeliveryModule } from '../delivery/delivery.module.js';
import { EscalationsModule } from '../escalations/escalations.module.js';
import { GraphModule } from '../whatsapp/graph.module.js';
import { KnowledgeModule } from '../knowledge/knowledge.module.js';
import { TranscriptionModule } from '../transcription/transcription.module.js';
import { OrdersModule } from '../orders/orders.module.js';
import { AgentDeliveryService } from './agent-delivery.service.js';
import { AgentTurnHandler, AgentTurnTrigger } from './agent-turn.handler.js';
import { SalesAgentService } from './sales-agent.service.js';
import { AiRulesController } from './ai-rules.controller.js';
import { SandboxController } from './sandbox/sandbox.controller.js';
import { SandboxService } from './sandbox/sandbox.service.js';
import { SalesContextService } from './context/sales-context.service.js';
import { SummarizeConversationHandler } from './summarize-conversation.handler.js';
import { SalesToolsFactory } from './tools/sales-tools.factory.js';

@Module({
  controllers: [SandboxController, AiRulesController],
  imports: [AiModule, CatalogModule, DeliveryModule, EscalationsModule, GraphModule, KnowledgeModule, OrdersModule, TranscriptionModule],
  providers: [SalesContextService, SummarizeConversationHandler, SalesToolsFactory, SalesAgentService, AgentDeliveryService, AgentTurnHandler, AgentTurnTrigger, SandboxService],
  exports: [SalesContextService, SummarizeConversationHandler, SalesToolsFactory, SalesAgentService],
})
export class SalesAgentModule {}
