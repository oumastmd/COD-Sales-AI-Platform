import { Module } from '@nestjs/common';
import { ConfigModule } from './config/config.module.js';
import { DatabaseModule } from './database/database.module.js';
import { EventsModule } from './events/events.module.js';
import { HealthController } from './health/health.controller.js';
import { LoggingModule } from './logging/logging.module.js';
import { AgentsModule } from './modules/agents/agents.module.js';
import { CatalogModule } from './modules/catalog/catalog.module.js';
import { OrdersModule } from './modules/orders/orders.module.js';

@Module({
  imports: [ConfigModule, LoggingModule, DatabaseModule, EventsModule, OrdersModule, CatalogModule, AgentsModule],
  controllers: [HealthController],
})
export class AppModule {}
