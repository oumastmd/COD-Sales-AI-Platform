import { Injectable, Logger, type OnModuleInit } from '@nestjs/common';
import { sql } from 'kysely';
import { DatabaseService } from '../../database/database.service.js';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';

export const PURGE_WEBHOOK_EVENTS_QUEUE = 'purge-webhook-events';
export const WEBHOOK_RETENTION_DAYS = 30;

/** Raw webhooks are kept 30 days: enough to replay one and to check Meta's real field names. */
@Injectable()
export class PurgeWebhookEventsHandler implements JobHandler, OnModuleInit {
  private readonly logger = new Logger(PurgeWebhookEventsHandler.name);
  readonly queue = PURGE_WEBHOOK_EVENTS_QUEUE;
  readonly queueOptions = { policy: 'short' } as const;
  // Every day at 03:30 UTC.
  readonly schedule = { cron: '30 3 * * *' };

  constructor(
    private readonly database: DatabaseService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle(): Promise<void> {
    const result = await this.database.db
      .deleteFrom('whatsapp_webhook_events')
      .where('received_at', '<', sql<Date>`now() - make_interval(days => ${WEBHOOK_RETENTION_DAYS})`)
      .executeTakeFirst();
    this.logger.log(`purged ${result.numDeletedRows} raw webhooks older than ${WEBHOOK_RETENTION_DAYS} days`);
  }
}
