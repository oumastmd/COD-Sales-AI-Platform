import { Injectable, type OnModuleInit } from '@nestjs/common';
import type { DeliveredEvent, EventSubscriber } from '../../events/event-subscriber.js';
import { EventsService } from '../../events/events.service.js';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';
import { SalesAgentService } from './sales-agent.service.js';

export const AGENT_TURN_QUEUE = 'agent-turn';
/** Seconds before trying again a turn that found another one running on the same conversation. */
const RETRY_DELAY_SECONDS = 10;
/** Seconds before looking again for the transcript of a voice note. */
const VOICE_RETRY_SECONDS = 3;

interface AgentTurn {
  shopId: string;
  conversationId: string;
}

/** The agent's turn as a background job: an AI call takes seconds, far too long to run inside the delivery of events. */
@Injectable()
export class AgentTurnHandler implements JobHandler<AgentTurn>, OnModuleInit {
  readonly queue = AGENT_TURN_QUEUE;
  // One waiting job per conversation; a burst makes one turn.
  readonly queueOptions = { policy: 'short' } as const;
  readonly workOptions = { pollingIntervalSeconds: 0.5 };

  constructor(
    private readonly agent: SalesAgentService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ shopId, conversationId }: AgentTurn): Promise<void> {
    const outcome = await this.agent.runTurn(shopId, conversationId);
    // Another turn is writing on this conversation: come back after it, to answer what arrived meanwhile.
    if (outcome.status === 'skipped' && (outcome.reason === 'turn_in_progress' || outcome.reason === 'waiting_transcription')) {
      await this.jobs.enqueue(AGENT_TURN_QUEUE, { shopId, conversationId }, { delaySeconds: outcome.reason === 'turn_in_progress' ? RETRY_DELAY_SECONDS : VOICE_RETRY_SECONDS, singletonKey: conversationId });
    }
  }
}

/** `ConversationReadyForAgent` (about 6 s after the customer's last message) starts a turn. */
@Injectable()
export class AgentTurnTrigger implements EventSubscriber, OnModuleInit {
  readonly name = 'sales-agent';
  readonly types = ['ConversationReadyForAgent'] as const;

  constructor(
    private readonly jobs: QueueService,
    private readonly events: EventsService,
  ) {}

  onModuleInit(): void {
    this.events.subscribe(this);
  }

  async handle(event: DeliveredEvent): Promise<void> {
    await this.jobs.enqueue(AGENT_TURN_QUEUE, { shopId: event.shopId, conversationId: event.subjectId }, { singletonKey: event.subjectId });
  }
}
