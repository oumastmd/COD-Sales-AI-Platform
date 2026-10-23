import { Module } from '@nestjs/common';
import { ConversationsModule } from '../conversations/conversations.module.js';
import { InboundMessageService } from './inbound-message.service.js';
import { DownloadMediaFailedHandler, DownloadMediaHandler } from './download-media.handler.js';
import { GraphClient } from './graph-client.js';
import { MediaStorageService } from './media-storage.service.js';
import { ProcessWebhookHandler } from './process-webhook.handler.js';
import { PurgeWebhookEventsHandler } from './purge-webhook-events.handler.js';
import { WhatsappWebhookController } from './whatsapp-webhook.controller.js';
import { WhatsappWebhookService } from './whatsapp-webhook.service.js';

@Module({
  imports: [ConversationsModule],
  controllers: [WhatsappWebhookController],
  providers: [GraphClient, MediaStorageService, DownloadMediaFailedHandler, DownloadMediaHandler, WhatsappWebhookService, InboundMessageService, ProcessWebhookHandler, PurgeWebhookEventsHandler],
})
export class WhatsappModule {}
