import { Injectable } from '@nestjs/common';
import type { Db } from '../database/database.service.js';
import type { EventActor } from '../database/types.js';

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

/**
 * The outbox. `record` runs in the transaction of the change it describes: the event exists if and only if the change does,
 * and is delivered afterwards (step 3), so it is never lost when the server restarts.
 */
@Injectable()
export class EventsService {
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
}
