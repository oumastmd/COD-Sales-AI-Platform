import { Injectable, Logger, type OnModuleInit } from '@nestjs/common';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';
import { PROCESS_WEBHOOK_QUEUE } from './whatsapp-webhook.service.js';

/** Reads a stored webhook: messages are recorded in step 5, statuses and costs in step 8. */
@Injectable()
export class ProcessWebhookHandler implements JobHandler<{ eventId: string }>, OnModuleInit {
  private readonly logger = new Logger(ProcessWebhookHandler.name);
  readonly queue = PROCESS_WEBHOOK_QUEUE;

  constructor(private readonly jobs: QueueService) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ eventId }: { eventId: string }): Promise<void> {
    // Not marked processed: the webhook stays pending until its content is handled.
    this.logger.log(`webhook ${eventId} waits for its processing (not implemented yet)`);
  }
}
