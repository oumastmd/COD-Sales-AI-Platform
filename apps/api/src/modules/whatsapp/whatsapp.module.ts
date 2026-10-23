import { Module } from '@nestjs/common';
import { ProcessWebhookHandler } from './process-webhook.handler.js';
import { PurgeWebhookEventsHandler } from './purge-webhook-events.handler.js';
import { WhatsappWebhookController } from './whatsapp-webhook.controller.js';
import { WhatsappWebhookService } from './whatsapp-webhook.service.js';

@Module({
  controllers: [WhatsappWebhookController],
  providers: [WhatsappWebhookService, ProcessWebhookHandler, PurgeWebhookEventsHandler],
})
export class WhatsappModule {}
