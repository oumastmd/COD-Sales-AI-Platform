import { Module } from '@nestjs/common';
import { AuthModule } from './auth/auth.module.js';
import { ConfigModule } from './config/config.module.js';
import { DatabaseModule } from './database/database.module.js';
import { EventsModule } from './events/events.module.js';
import { HealthController } from './health/health.controller.js';
import { LoggingModule } from './logging/logging.module.js';
import { QueueModule } from './queue/queue.module.js';
import { AiModule } from './modules/ai/ai.module.js';
import { AgentsModule } from './modules/agents/agents.module.js';
import { CatalogModule } from './modules/catalog/catalog.module.js';
import { ConversationsModule } from './modules/conversations/conversations.module.js';
import { KnowledgeModule } from './modules/knowledge/knowledge.module.js';
import { OrdersModule } from './modules/orders/orders.module.js';
import { SalesAgentModule } from './modules/sales-agent/sales-agent.module.js';
import { SupervisorModule } from './modules/supervisor/supervisor.module.js';
import { TranscriptionModule } from './modules/transcription/transcription.module.js';
import { StatsModule } from './modules/stats/stats.module.js';
import { WhatsappModule } from './modules/whatsapp/whatsapp.module.js';

@Module({
  imports: [ConfigModule, LoggingModule, DatabaseModule, AuthModule, QueueModule, EventsModule, OrdersModule, CatalogModule, AgentsModule, AiModule, SalesAgentModule, KnowledgeModule, SupervisorModule, TranscriptionModule, ConversationsModule, WhatsappModule, StatsModule],
  controllers: [HealthController],
})
export class AppModule {}
