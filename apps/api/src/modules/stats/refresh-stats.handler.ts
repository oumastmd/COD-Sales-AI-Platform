import { Injectable, Logger, type OnModuleInit } from '@nestjs/common';
import { sql } from 'kysely';
import { DatabaseService } from '../../database/database.service.js';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';

export const REFRESH_STATS_QUEUE = 'refresh-stats';

/**
 * Recomputes, for every shop, the figures of the home screen, the statistics and the costs and the feed « Ce que l’IA vient de
 * faire » (`app.refresh_shop_stats`). Every minute: they come from the shop's own rows, so running it twice changes nothing.
 */
@Injectable()
export class RefreshStatsHandler implements JobHandler, OnModuleInit {
  private readonly logger = new Logger(RefreshStatsHandler.name);
  readonly queue = REFRESH_STATS_QUEUE;
  readonly queueOptions = { policy: 'short' } as const;
  readonly schedule = { cron: '* * * * *' };

  constructor(
    private readonly database: DatabaseService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle(): Promise<void> {
    await this.refreshAll();
  }

  async refreshAll(): Promise<void> {
    const shops = await this.database.db.selectFrom('shops').select('id').execute();
    for (const shop of shops) {
      try {
        await sql`select app.refresh_shop_stats(${shop.id})`.execute(this.database.db);
      } catch (error) {
        // One shop's figures must not stop the others'.
        this.logger.error(`stats of shop ${shop.id}: ${error instanceof Error ? error.message : error}`);
      }
    }
  }
}
