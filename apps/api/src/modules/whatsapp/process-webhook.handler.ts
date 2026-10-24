import { Injectable, Logger, type OnModuleInit } from '@nestjs/common';
import { DatabaseService } from '../../database/database.service.js';
import { EventsService } from '../../events/events.service.js';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';
import { ConversationsService } from '../conversations/conversations.service.js';
import { DOWNLOAD_MEDIA_QUEUE } from './download-media.handler.js';
import { GraphClient } from './graph-client.js';
import { MediaStorageService } from './media-storage.service.js';
import { InboundMessageService } from './inbound-message.service.js';
import { inboundMessage, messagesValue } from './inbound-message.js';
import { UnknownMessageError, MessageStatusService } from './message-status.service.js';
import { statusItem } from './message-status.js';
import { webhookEnvelope } from './webhook.schema.js';
import { PROCESS_WEBHOOK_QUEUE } from './whatsapp-webhook.service.js';

/**
 * Reads a stored webhook: the messages of the customers are recorded (step 5), the delivery statuses and their costs applied (step 8).
 * The whole webhook is one transaction, marked processed at the end, so a replay never records anything twice.
 */
@Injectable()
export class ProcessWebhookHandler implements JobHandler<{ eventId: string }>, OnModuleInit {
  private readonly logger = new Logger(ProcessWebhookHandler.name);
  readonly queue = PROCESS_WEBHOOK_QUEUE;
  // A message should appear in the app within a second or two.
  readonly workOptions = { pollingIntervalSeconds: 0.5 };

  constructor(
    private readonly database: DatabaseService,
    private readonly inbound: InboundMessageService,
    private readonly events: EventsService,
    private readonly conversations: ConversationsService,
    private readonly jobs: QueueService,
    private readonly graph: GraphClient,
    private readonly storage: MediaStorageService,
    private readonly statuses: MessageStatusService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ eventId }: { eventId: string }): Promise<void> {
    const mediaMessages: string[] = [];
    const touched = await this.database.transaction(async (tx) => {
      // The lock makes two workers (or a retry) wait for each other on the same webhook.
      const event = await tx.selectFrom('whatsapp_webhook_events').selectAll().where('id', '=', eventId).forUpdate().executeTakeFirst();
      if (!event || event.processed_at || !event.shop_id) return [];

      const touchedConversations = new Map<string, string>();
      const envelope = webhookEnvelope.parse(event.payload);
      for (const entry of envelope.entry) {
        for (const change of entry.changes) {
          if (change.field !== 'messages') continue;
          const value = messagesValue.safeParse(change.value);
          if (!value.success) continue;
          for (const raw of value.data.messages ?? []) {
            const message = inboundMessage.safeParse(raw);
            if (!message.success) {
              // Kept in the raw webhook; one odd message must not block the others.
              this.logger.warn(`webhook ${eventId}: a message was skipped (unexpected shape)`);
              continue;
            }
            const profile = value.data.contacts?.find((contact) => contact.wa_id === message.data.from)?.profile?.name;
            const recorded = await this.inbound.record(tx, event.shop_id, profile, message.data, value.data.metadata?.phone_number_id);
            if (recorded.created) touchedConversations.set(recorded.conversationId, event.shop_id);
            if (recorded.hasMedia && recorded.messageId) mediaMessages.push(recorded.messageId);
          }
        }
      }
      for (const entry of envelope.entry) {
        for (const change of entry.changes) {
          if (change.field !== 'messages') continue;
          const value = messagesValue.safeParse(change.value);
          if (!value.success) continue;
          for (const raw of value.data.statuses ?? []) {
            const item = statusItem.safeParse(raw);
            if (!item.success) {
              this.logger.warn(`webhook ${eventId}: a status was skipped (unexpected shape)`);
              continue;
            }
            try {
              await this.statuses.apply(tx, event.shop_id, item.data);
            } catch (error) {
              if (!(error instanceof UnknownMessageError)) throw error;
              // The status can reach us before the send job has saved the wamid: retry for a couple of minutes. After that
              // it is a message sent from the phone itself (not ours to track).
              if (Date.now() - event.received_at.getTime() < 2 * 60_000) throw error;
              this.logger.warn(`webhook ${eventId}: status for a message we do not know, ignored`);
            }
          }
        }
      }
      await tx.updateTable('whatsapp_webhook_events').set({ processed_at: new Date(), error: null }).where('id', '=', eventId).execute();
      return [...touchedConversations];
    });

    // After the commit: the agent will read the burst of messages a few seconds after the last one.
    for (const [conversationId, shopId] of touched) await this.conversations.scheduleTurn(shopId, conversationId);
    if (touched.length > 0) await this.events.requestDelivery();

    // The files come after: the message is already in the app, the voice note or photo follows.
    if (this.graph.configured && this.storage.configured) {
      for (const messageId of mediaMessages) await this.jobs.enqueue(DOWNLOAD_MEDIA_QUEUE, { messageId });
    } else if (mediaMessages.length > 0) {
      this.logger.warn(`${mediaMessages.length} media not downloaded: WHATSAPP_ACCESS_TOKEN or the Storage settings are missing`);
    }
  }
}
