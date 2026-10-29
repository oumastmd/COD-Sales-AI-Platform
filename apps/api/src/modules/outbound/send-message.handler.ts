import { Injectable, Logger, type OnModuleInit } from '@nestjs/common';
import { sql } from 'kysely';
import { DatabaseService } from '../../database/database.service.js';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';
import { GraphClient, PermanentSendError } from '../whatsapp/graph-client.js';
import { MediaStorageService } from '../whatsapp/media-storage.service.js';
import { formatRecap } from './recap-text.js';
import { SEND_MESSAGE_FAILED_QUEUE, SEND_MESSAGE_QUEUE } from './outbound-message.service.js';
import type { Choices } from '../sales-agent/menus/menus.js';

/** One message, or several to send in this order (the photo, the text, the summary of one reply of the AI). */
interface SendJob {
  messageId?: string;
  messageIds?: string[];
}

const idsOf = (job: SendJob): string[] => job.messageIds ?? (job.messageId ? [job.messageId] : []);

async function markFailed(database: DatabaseService, messageId: string, reason: string): Promise<void> {
  await database.db
    .updateTable('messages')
    .set({ status: 'failed', payload: sql`payload || ${JSON.stringify({ send_error: reason })}::jsonb` })
    .where('id', '=', messageId)
    .where('wa_message_id', 'is', null)
    .execute();
}

/**
 * Sends a stored message to WhatsApp and records the `wamid` Meta gives it. A message that already has its `wamid` is not sent
 * again. (If the server dies between Meta accepting the message and the `wamid` being saved, a retry would send it twice:
 * WhatsApp has no idempotency key, so this narrow window is accepted.)
 */
@Injectable()
export class SendMessageHandler implements JobHandler<SendJob>, OnModuleInit {
  private readonly logger = new Logger(SendMessageHandler.name);
  readonly queue = SEND_MESSAGE_QUEUE;
  readonly queueOptions = { deadLetter: SEND_MESSAGE_FAILED_QUEUE } as const;
  readonly workOptions = { pollingIntervalSeconds: 0.5 };

  constructor(
    private readonly database: DatabaseService,
    private readonly graph: GraphClient,
    private readonly media: MediaStorageService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle(job: SendJob): Promise<void> {
    for (const messageId of idsOf(job)) await this.sendOne(messageId);
  }

  private async sendOne(messageId: string): Promise<void> {
    const message = await this.database.db
      .selectFrom('messages')
      .innerJoin('conversations', (join) => join.onRef('conversations.id', '=', 'messages.conversation_id').onRef('conversations.shop_id', '=', 'messages.shop_id'))
      .innerJoin('customers', (join) => join.onRef('customers.id', '=', 'conversations.customer_id').onRef('customers.shop_id', '=', 'conversations.shop_id'))
      .select(['messages.id', 'messages.shop_id', 'messages.kind', 'messages.body', 'messages.media_path', 'messages.is_template', 'messages.payload', 'messages.wa_message_id', 'messages.status', 'customers.wa_id', 'conversations.channel_id'])
      .where('messages.id', '=', messageId)
      .where('messages.sender', 'in', ['seller', 'ai'])
      .executeTakeFirst();
    if (!message || message.wa_message_id || message.status === 'failed') return;

    // The number the customer wrote to; a conversation without one (never reached by a webhook) uses the shop's active number.
    const channels = this.database.db.selectFrom('whatsapp_channels').select('phone_number_id').where('shop_id', '=', message.shop_id).where('active', '=', true);
    const channel = await (message.channel_id ? channels.where('id', '=', message.channel_id) : channels.orderBy('created_at')).executeTakeFirst();
    if (!channel || !message.wa_id) {
      await markFailed(this.database, messageId, 'no WhatsApp number to send from or to');
      return;
    }

    try {
      const template = (message.payload as { template?: { name: string; language: string; params?: string[] } }).template;
      const phoneNumberId = channel.phone_number_id;
      let wamid: string;
      if (message.is_template && template) {
        wamid = await this.graph.sendTemplate(phoneNumberId, message.wa_id, template.name, template.language, template.params ? [{ type: 'body', parameters: template.params.map((text) => ({ type: 'text', text })) }] : undefined);
      } else if ((message.kind === 'image' || message.kind === 'video') && message.media_path) {
        const media = { link: await this.media.signedUrl(message.media_path) };
        wamid = message.kind === 'image' ? await this.graph.sendImage(phoneNumberId, message.wa_id, media, message.body ?? undefined) : await this.graph.sendVideo(phoneNumberId, message.wa_id, media, message.body ?? undefined);
      } else if (message.kind === 'recap') {
        const recap = message.payload as Parameters<typeof formatRecap>[0] & { choices?: Choices };
        // With its buttons (« تأكيد الطلب ») when the shop uses clickable menus.
        wamid = recap.choices ? await this.graph.sendInteractive(phoneNumberId, message.wa_id, formatRecap(recap), recap.choices) : await this.graph.sendText(phoneNumberId, message.wa_id, formatRecap(recap));
      } else if (message.kind === 'choices') {
        const { choices } = message.payload as unknown as { choices: Choices };
        wamid = await this.graph.sendInteractive(phoneNumberId, message.wa_id, message.body ?? '', choices);
      } else {
        wamid = await this.graph.sendText(phoneNumberId, message.wa_id, message.body ?? '');
      }
      await this.database.db.updateTable('messages').set({ wa_message_id: wamid, status: 'sent' }).where('id', '=', messageId).execute();
    } catch (error) {
      if (!(error instanceof PermanentSendError)) throw error; // retried, then handed to the failed queue
      this.logger.warn(`message ${messageId} refused by WhatsApp: ${error.message}`);
      await markFailed(this.database, messageId, error.message);
    }
  }
}

/** The retries are over: the message is marked failed so the seller sees it. */
@Injectable()
export class SendMessageFailedHandler implements JobHandler<SendJob>, OnModuleInit {
  private readonly logger = new Logger(SendMessageFailedHandler.name);
  readonly queue = SEND_MESSAGE_FAILED_QUEUE;
  readonly queueOptions = { retryLimit: 0 } as const;

  constructor(
    private readonly database: DatabaseService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle(job: SendJob): Promise<void> {
    for (const messageId of idsOf(job)) {
      this.logger.error(`message ${messageId}: sending failed after all retries`);
      await markFailed(this.database, messageId, 'sending failed after several attempts');
    }
  }
}
