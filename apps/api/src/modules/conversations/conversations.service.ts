import { Inject, Injectable } from '@nestjs/common';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';
import { QueueService } from '../../queue/queue.service.js';
import { CONVERSATION_TURN_QUEUE } from './conversation-turn.handler.js';

@Injectable()
export class ConversationsService {
  constructor(
    private readonly queue: QueueService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  /**
   * A message of the customer arrived: the conversation will be ready for the agent a few seconds after the LAST message
   * of the burst. Three messages in a row make one `conversation-turn` job.
   */
  async scheduleTurn(shopId: string, conversationId: string): Promise<void> {
    await this.queue.debounce(CONVERSATION_TURN_QUEUE, conversationId, { shopId, conversationId }, this.env.CONVERSATION_TURN_DELAY_SECONDS);
  }
}
