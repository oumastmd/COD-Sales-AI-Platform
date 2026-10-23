import { Module } from '@nestjs/common';
import { OutboundModule } from '../outbound/outbound.module.js';
import { ConversationTurnHandler } from './conversation-turn.handler.js';
import { ConversationsController } from './conversations.controller.js';
import { ConversationsService } from './conversations.service.js';

@Module({
  imports: [OutboundModule],
  controllers: [ConversationsController],
  providers: [ConversationsService, ConversationTurnHandler],
  exports: [ConversationsService],
})
export class ConversationsModule {}
