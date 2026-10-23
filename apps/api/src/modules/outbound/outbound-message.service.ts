import { Injectable, NotFoundException, UnprocessableEntityException, ConflictException } from '@nestjs/common';
import { DatabaseService } from '../../database/database.service.js';
import { EventsService } from '../../events/events.service.js';
import { QueueService } from '../../queue/queue.service.js';

export const SEND_MESSAGE_QUEUE = 'send-message';
export const SEND_MESSAGE_FAILED_QUEUE = 'send-message-failed';
/** Free-form messages are allowed for 24 hours after the customer's last message; after that, templates only. */
export const CUSTOMER_SERVICE_WINDOW_MS = 24 * 3600_000;

export type OutboundContent =
  | { type: 'text'; text: string }
  /** `text` is the filled-in wording the seller sees in the conversation; Meta sends the approved template. */
  | { type: 'template'; name: string; language: string; text: string };

export class WindowClosedError extends UnprocessableEntityException {
  constructor() {
    super('the 24-hour window is closed: only an approved template can be sent');
  }
}

@Injectable()
export class OutboundMessageService {
  constructor(
    private readonly database: DatabaseService,
    private readonly events: EventsService,
    private readonly queue: QueueService,
  ) {}

  /**
   * The seller's message: stored first as « pending » (no wamid, no status) so it shows in the app at once, then sent by the
   * `send-message` job. Outside the 24-hour window only a template is accepted.
   */
  async queueSellerMessage(shopId: string, conversationId: string, content: OutboundContent, now = new Date()): Promise<{ id: string }> {
    const id = await this.database.transaction(async (tx) => {
      const conversation = await tx
        .selectFrom('conversations')
        .select(['id', 'customer_id', 'last_customer_message_at'])
        .where('id', '=', conversationId)
        .where('shop_id', '=', shopId)
        .executeTakeFirst();
      if (!conversation) throw new NotFoundException('conversation not found');
      const channel = await tx.selectFrom('whatsapp_channels').select('id').where('shop_id', '=', shopId).where('active', '=', true).executeTakeFirst();
      if (!channel) throw new ConflictException('this shop has no active WhatsApp number');

      const lastWrote = conversation.last_customer_message_at;
      const open = lastWrote !== null && now.getTime() - lastWrote.getTime() < CUSTOMER_SERVICE_WINDOW_MS;
      if (content.type === 'text' && !open) throw new WindowClosedError();

      const message = await tx
        .insertInto('messages')
        .values({
          shop_id: shopId,
          conversation_id: conversationId,
          kind: 'text',
          sender: 'seller',
          body: content.text,
          is_template: content.type === 'template',
          payload: JSON.stringify(content.type === 'template' ? { template: { name: content.name, language: content.language } } : {}),
          created_at: now,
        })
        .returning('id')
        .executeTakeFirstOrThrow();
      await tx.updateTable('conversations').set({ last_activity_at: now }).where('id', '=', conversationId).execute();
      await this.events.record(tx, {
        shopId,
        type: 'SellerMessageQueued',
        actor: 'seller',
        subjectType: 'conversation',
        subjectId: conversationId,
        payload: { messageId: message.id, template: content.type === 'template' },
      });
      return message.id;
    });
    await this.queue.enqueue(SEND_MESSAGE_QUEUE, { messageId: id });
    await this.events.requestDelivery();
    return { id };
  }
}
