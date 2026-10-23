import { Module } from '@nestjs/common';
import { ConfigModule } from './config/config.module.js';
import { HealthController } from './health/health.controller.js';
import { LoggingModule } from './logging/logging.module.js';

@Module({
  imports: [ConfigModule, LoggingModule],
  controllers: [HealthController],
})
export class AppModule {}
