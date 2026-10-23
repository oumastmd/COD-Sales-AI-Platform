import { Injectable, type OnModuleInit } from '@nestjs/common';
import { DatabaseService } from '../../database/database.service.js';
import { EventsService } from '../../events/events.service.js';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';

export const CONVERSATION_TURN_QUEUE = 'conversation-turn';

interface ConversationTurn {
  shopId: string;
  conversationId: string;
}

/**
 * The customer has stopped writing. In M2 the job only says so (`ConversationReadyForAgent`); the sales agent (M3) subscribes
 * to that event to read the burst of messages and answer.
 */
@Injectable()
export class ConversationTurnHandler implements JobHandler<ConversationTurn>, OnModuleInit {
  readonly queue = CONVERSATION_TURN_QUEUE;
  // At most one waiting job per conversation (its singleton key).
  readonly queueOptions = { policy: 'short' } as const;

  constructor(
    private readonly database: DatabaseService,
    private readonly events: EventsService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ shopId, conversationId }: ConversationTurn): Promise<void> {
    await this.database.transaction((tx) =>
      this.events.record(tx, { shopId, type: 'ConversationReadyForAgent', actor: 'system', subjectType: 'conversation', subjectId: conversationId }),
    );
    await this.events.requestDelivery();
  }
}
