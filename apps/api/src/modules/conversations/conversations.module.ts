import { Module } from '@nestjs/common';
import { ConversationTurnHandler } from './conversation-turn.handler.js';
import { ConversationsService } from './conversations.service.js';

@Module({ providers: [ConversationsService, ConversationTurnHandler], exports: [ConversationsService] })
export class ConversationsModule {}
