import { Injectable, type OnModuleInit } from '@nestjs/common';
import type { DeliveredEvent, EventSubscriber } from '../../events/event-subscriber.js';
import type { Db } from '../../database/database.service.js';
import { EventsService } from '../../events/events.service.js';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';
import { SupervisorService } from './supervisor.service.js';

export const ASSESS_ORDER_QUEUE = 'assess-order';

interface AssessOrder {
  shopId: string;
  orderId: string;
}

/** The supervisor's look at an order that just reached « À valider » (a job: it may ask the AI, which takes seconds). */
@Injectable()
export class AssessOrderHandler implements JobHandler<AssessOrder>, OnModuleInit {
  readonly queue = ASSESS_ORDER_QUEUE;

  constructor(
    private readonly supervisor: SupervisorService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ shopId, orderId }: AssessOrder): Promise<void> {
    await this.supervisor.assessOrder(shopId, orderId);
  }
}

/** Every 5 minutes: assesses the orders waiting for validation that no one has looked at (missed events, orders from before). */
@Injectable()
export class AssessPendingOrdersHandler implements JobHandler<Record<string, never>>, OnModuleInit {
  readonly queue = 'assess-pending-orders';
  readonly queueOptions = { policy: 'short' } as const;
  readonly schedule = { cron: '*/5 * * * *' };

  constructor(
    private readonly supervisor: SupervisorService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle(): Promise<void> {
    await this.supervisor.assessPending();
  }
}

/**
 * Listens to the status of orders. Reaching « À valider » (by anyone) starts an assessment; the seller leaving it records
 * her decision. The supervisor ignores its own events, so it never reacts to itself.
 */
@Injectable()
export class SupervisorTrigger implements EventSubscriber, OnModuleInit {
  readonly name = 'supervisor';
  readonly types = ['OrderStatusChanged'] as const;

  constructor(
    private readonly supervisor: SupervisorService,
    private readonly jobs: QueueService,
    private readonly events: EventsService,
  ) {}

  onModuleInit(): void {
    this.events.subscribe(this);
  }

  async handle(event: DeliveredEvent, tx: Db): Promise<void> {
    if (event.actor === 'supervisor') return;
    const { from, to } = event.payload as { from?: string; to?: string };
    if (to === 'to_validate') {
      await this.jobs.enqueue(ASSESS_ORDER_QUEUE, { shopId: event.shopId, orderId: event.subjectId }, { singletonKey: event.subjectId });
    } else if (from === 'to_validate' && event.actor === 'seller' && to) {
      await this.supervisor.recordDecision(tx, event.shopId, event.subjectId, to);
    }
  }
}
