import { Injectable, type OnModuleInit } from '@nestjs/common';
import { sql } from 'kysely';
import { DatabaseService } from '../../database/database.service.js';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';
import { SEND_MESSAGE_QUEUE } from '../outbound/outbound-message.service.js';
import { AnswerAdapterService } from './answer-adapter.service.js';

export const RELAY_ANSWER_QUEUE = 'relay-answer';

interface RelayJob {
  messageId: string;
}

/**
 * The seller's answer reaches the customer in her language and script. Rewording takes a model call (seconds): it is done here,
 * after the app got its answer, so the seller is never left waiting on a button. Run twice, it sends once (the message is only
 * sent while it is still « pending »).
 */
@Injectable()
export class RelayAnswerHandler implements JobHandler<RelayJob>, OnModuleInit {
  readonly queue = RELAY_ANSWER_QUEUE;

  constructor(
    private readonly database: DatabaseService,
    private readonly adapter: AnswerAdapterService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ messageId }: RelayJob): Promise<void> {
    const message = await this.database.db
      .selectFrom('messages')
      .innerJoin('conversations', (join) => join.onRef('conversations.id', '=', 'messages.conversation_id').onRef('conversations.shop_id', '=', 'messages.shop_id'))
      .select(['messages.id', 'messages.shop_id', 'messages.conversation_id', 'messages.original_body', 'messages.payload', 'conversations.language'])
      .where('messages.id', '=', messageId)
      .executeTakeFirst();
    if (!message) return;
    const payload = message.payload as { relay_pending?: boolean; question?: string };
    if (!payload.relay_pending) return;

    const adapted = await this.adapter.adapt({ shopId: message.shop_id, conversationId: message.conversation_id, sandbox: false }, message.original_body ?? '', payload.question ?? '', message.language);
    await this.database.db
      .updateTable('messages')
      .set({ body: adapted, payload: sql`payload - 'relay_pending' - 'question'` })
      .where('id', '=', messageId)
      .execute();
    await this.jobs.enqueue(SEND_MESSAGE_QUEUE, { messageId });
  }
}
