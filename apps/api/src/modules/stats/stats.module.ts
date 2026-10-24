import { Module } from '@nestjs/common';
import { RefreshStatsHandler } from './refresh-stats.handler.js';

@Module({ providers: [RefreshStatsHandler] })
export class StatsModule {}
