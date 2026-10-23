import { Module } from '@nestjs/common';
import { CostsModule } from '../costs/costs.module.js';
import { ConversationsModule } from '../conversations/conversations.module.js';
import { InboundMessageService } from './inbound-message.service.js';
import { DownloadMediaFailedHandler, DownloadMediaHandler } from './download-media.handler.js';
import { GraphModule } from './graph.module.js';
import { MediaStorageService } from './media-storage.service.js';
import { MessageStatusService } from './message-status.service.js';
import { ProcessWebhookHandler } from './process-webhook.handler.js';
import { PurgeWebhookEventsHandler } from './purge-webhook-events.handler.js';
import { WhatsappWebhookController } from './whatsapp-webhook.controller.js';
import { WhatsappWebhookService } from './whatsapp-webhook.service.js';

@Module({
  imports: [ConversationsModule, GraphModule, CostsModule],
  controllers: [WhatsappWebhookController],
  providers: [MessageStatusService, MediaStorageService, DownloadMediaFailedHandler, DownloadMediaHandler, WhatsappWebhookService, InboundMessageService, ProcessWebhookHandler, PurgeWebhookEventsHandler],
})
export class WhatsappModule {}
