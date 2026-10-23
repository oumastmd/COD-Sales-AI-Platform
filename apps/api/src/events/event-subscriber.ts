import type { Db } from '../database/database.service.js';
import type { EventActor } from '../database/types.js';

export interface DeliveredEvent {
  id: string;
  shopId: string;
  type: string;
  actor: EventActor;
  subjectType: string;
  subjectId: string;
  payload: Record<string, unknown>;
  occurredAt: Date;
}

/**
 * Someone who reacts to events (the sales agent, the supervisor...). It must be idempotent: an event can be delivered twice
 * (a crash between the effect and the mark « delivered »). What it writes through `tx` is rolled back with a failed delivery.
 */
export interface EventSubscriber {
  readonly name: string;
  /** The event types it wants, or `'*'` for all of them. */
  readonly types: readonly string[] | '*';
  handle(event: DeliveredEvent, tx: Db): Promise<void>;
}
