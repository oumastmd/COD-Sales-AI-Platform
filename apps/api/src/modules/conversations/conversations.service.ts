import { Inject, Injectable, NotFoundException } from '@nestjs/common';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';
import { DatabaseService } from '../../database/database.service.js';
import type { ConversationMode, EventActor, SystemEvent } from '../../database/types.js';
import { EventsService } from '../../events/events.service.js';
import { QueueService } from '../../queue/queue.service.js';
import { CONVERSATION_TURN_QUEUE } from './conversation-turn.handler.js';

@Injectable()
export class ConversationsService {
  constructor(
    private readonly queue: QueueService,
    private readonly database: DatabaseService,
    private readonly events: EventsService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  /**
   * A message of the customer arrived: the conversation will be ready for the agent a few seconds after the LAST message
   * of the burst. Three messages in a row make one `conversation-turn` job.
   */
  async scheduleTurn(shopId: string, conversationId: string): Promise<void> {
    await this.queue.debounce(CONVERSATION_TURN_QUEUE, conversationId, { shopId, conversationId }, this.env.CONVERSATION_TURN_DELAY_SECONDS);
  }

  /** The shop of a conversation, to check access before acting on it. Null when it does not exist. */
  async shopOf(conversationId: string): Promise<string | null> {
    const row = await this.database.db.selectFrom('conversations').select('shop_id').where('id', '=', conversationId).executeTakeFirst();
    return row?.shop_id ?? null;
  }

  /** The seller opened the conversation: nothing is left to read. */
  async markRead(shopId: string, conversationId: string): Promise<void> {
    const done = await this.database.db
      .updateTable('conversations')
      .set({ unread_count: 0 })
      .where('id', '=', conversationId)
      .where('shop_id', '=', shopId)
      .where('unread_count', '>', 0)
      .executeTakeFirst();
    // Already read is fine; a conversation that does not exist was refused by the access check.
    void done;
  }

  /** The seller answers herself: the AI stops. A system line says so in the conversation. Nothing happens if she already has it. */
  takeover(shopId: string, conversationId: string, actor: EventActor = 'seller'): Promise<ConversationMode> {
    return this.switchMode(shopId, conversationId, actor, 'seller', 'taken_over', (mode) => mode === 'seller');
  }

  /** The seller gives the conversation back to the AI. Nothing happens if the AI already has it. */
  handback(shopId: string, conversationId: string, actor: EventActor = 'seller'): Promise<ConversationMode> {
    return this.switchMode(shopId, conversationId, actor, 'ai', 'handed_back', (mode) => mode === 'ai');
  }

  private async switchMode(
    shopId: string,
    conversationId: string,
    actor: EventActor,
    to: ConversationMode,
    line: SystemEvent,
    alreadyThere: (mode: ConversationMode) => boolean,
  ): Promise<ConversationMode> {
    const result = await this.database.transaction(async (tx) => {
      const conversation = await tx
        .selectFrom('conversations')
        .select('mode')
        .where('id', '=', conversationId)
        .where('shop_id', '=', shopId)
        .forUpdate()
        .executeTakeFirst();
      if (!conversation) throw new NotFoundException('conversation not found');
      if (alreadyThere(conversation.mode)) return { mode: conversation.mode, changed: false };
      await tx.updateTable('conversations').set({ mode: to }).where('id', '=', conversationId).execute();
      await tx
        .insertInto('messages')
        .values({ shop_id: shopId, conversation_id: conversationId, kind: 'system', sender: 'system', system_event: line, payload: '{}' })
        .execute();
      await this.events.record(tx, {
        shopId,
        type: to === 'seller' ? 'ConversationTakenOver' : 'ConversationHandedBack',
        actor,
        subjectType: 'conversation',
        subjectId: conversationId,
        payload: { from: conversation.mode, to },
      });
      return { mode: to, changed: true };
    });
    if (result.changed) await this.events.requestDelivery();
    return result.mode;
  }
}
