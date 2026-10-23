import { Injectable } from '@nestjs/common';
import type { Db } from '../database/database.service.js';
import type { EventActor } from '../database/types.js';
import { QueueService } from '../queue/queue.service.js';
import type { EventSubscriber } from './event-subscriber.js';

export interface DomainEventInput {
  shopId: string;
  /** `OrderStatusChanged`, `OrderValidated`, `MessageReceived`... */
  type: string;
  /** Who caused it: an agent must not react in a loop to its own actions. */
  actor: EventActor;
  subjectType: string;
  subjectId: string;
  payload?: Record<string, unknown>;
}

export const DISPATCH_EVENTS_QUEUE = 'dispatch-events';

/**
 * The outbox. `record` runs in the transaction of the change it describes: the event exists if and only if the change does,
 * and is delivered afterwards by the `dispatch-events` job, so it is never lost when the server restarts.
 */
@Injectable()
export class EventsService {
  private readonly subscribers: EventSubscriber[] = [];

  constructor(private readonly queue: QueueService) {}

  async record(db: Db, event: DomainEventInput): Promise<string> {
    const row = await db
      .insertInto('domain_events')
      .values({
        shop_id: event.shopId,
        type: event.type,
        actor: event.actor,
        subject_type: event.subjectType,
        subject_id: event.subjectId,
        payload: JSON.stringify(event.payload ?? {}),
      })
      .returning('id')
      .executeTakeFirstOrThrow();
    return row.id;
  }

  subscribe(subscriber: EventSubscriber): void {
    this.subscribers.push(subscriber);
  }

  subscribersOf(type: string): EventSubscriber[] {
    return this.subscribers.filter((s) => s.types === '*' || s.types.includes(type));
  }

  /**
   * Asks for a delivery now, once the transaction that recorded events has committed. A recurring job delivers anyway, so
   * a lost request only delays events (by a minute at most).
   */
  async requestDelivery(): Promise<void> {
    await this.queue.enqueue(DISPATCH_EVENTS_QUEUE);
  }
}
