import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module.js';
import { EmbedKnowledgeHandler } from './embed-knowledge.handler.js';
import { KnowledgeService } from './knowledge.service.js';

@Module({ imports: [AiModule], providers: [KnowledgeService, EmbedKnowledgeHandler], exports: [KnowledgeService] })
export class KnowledgeModule {}
