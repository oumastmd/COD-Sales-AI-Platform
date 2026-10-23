import { Module } from '@nestjs/common';
import { PurgeWebhookEventsHandler } from './purge-webhook-events.handler.js';

@Module({ providers: [PurgeWebhookEventsHandler] })
export class WhatsappModule {}
