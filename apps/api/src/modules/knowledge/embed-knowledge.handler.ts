import { Injectable, type OnModuleInit } from '@nestjs/common';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';
import { KnowledgeService } from './knowledge.service.js';

export const EMBED_KNOWLEDGE_QUEUE = 'embed-knowledge';

/** Every minute: the new or edited learned answers get their vector (a few seconds after the seller saves them). */
@Injectable()
export class EmbedKnowledgeHandler implements JobHandler<Record<string, never>>, OnModuleInit {
  readonly queue = EMBED_KNOWLEDGE_QUEUE;
  readonly queueOptions = { policy: 'short' } as const;
  readonly schedule = { cron: '* * * * *' };

  constructor(
    private readonly knowledge: KnowledgeService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle(): Promise<void> {
    await this.knowledge.embedPending();
  }
}
