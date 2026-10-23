import { Module } from '@nestjs/common';
import { ConfigModule } from './config/config.module.js';
import { DatabaseModule } from './database/database.module.js';
import { HealthController } from './health/health.controller.js';
import { LoggingModule } from './logging/logging.module.js';
import { OrdersModule } from './modules/orders/orders.module.js';

@Module({
  imports: [ConfigModule, LoggingModule, DatabaseModule, OrdersModule],
  controllers: [HealthController],
})
export class AppModule {}
