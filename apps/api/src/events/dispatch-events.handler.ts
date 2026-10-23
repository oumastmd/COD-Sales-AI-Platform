import { Injectable, type OnModuleInit } from '@nestjs/common';
import { DatabaseService } from '../database/database.service.js';
import { QueueService } from '../queue/queue.service.js';
import type { JobHandler } from '../queue/job-handler.js';
import { DISPATCH_EVENTS_QUEUE, EventsService } from './events.service.js';
import type { DeliveredEvent } from './event-subscriber.js';

const BATCH = 100;

/**
 * Hands the recorded events to their subscribers, in the order they were recorded. A batch is one transaction: if a
 * subscriber fails, nothing in the batch is marked delivered and the job is retried (so a failing subscriber holds the later
 * events back rather than letting them overtake: events of one object keep their order).
 */
@Injectable()
export class DispatchEventsHandler implements JobHandler, OnModuleInit {
  readonly queue = DISPATCH_EVENTS_QUEUE;
  // One request waits at most: the next ones are absorbed by it.
  readonly queueOptions = { policy: 'short' } as const;
  // Safety net in case a delivery request was lost.
  readonly schedule = { cron: '* * * * *' };

  constructor(
    private readonly database: DatabaseService,
    private readonly events: EventsService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle(): Promise<void> {
    while ((await this.deliverBatch()) === BATCH) {
      // more events are waiting
    }
  }

  private deliverBatch(): Promise<number> {
    return this.database.transaction(async (tx) => {
      // skipLocked: two workers never take the same events.
      const rows = await tx
        .selectFrom('domain_events')
        .selectAll()
        .where('delivered_at', 'is', null)
        .orderBy('seq')
        .limit(BATCH)
        .forUpdate()
        .skipLocked()
        .execute();
      for (const row of rows) {
        const event: DeliveredEvent = {
          id: row.id,
          shopId: row.shop_id,
          type: row.type,
          actor: row.actor,
          subjectType: row.subject_type,
          subjectId: row.subject_id,
          payload: row.payload as Record<string, unknown>,
          occurredAt: row.occurred_at,
        };
        for (const subscriber of this.events.subscribersOf(event.type)) await subscriber.handle(event, tx);
      }
      if (rows.length > 0) {
        await tx
          .updateTable('domain_events')
          .set({ delivered_at: new Date() })
          .where('id', 'in', rows.map((row) => row.id))
          .execute();
      }
      return rows.length;
    });
  }
}
