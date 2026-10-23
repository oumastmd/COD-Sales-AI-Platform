import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module.js';
import { GraphModule } from '../whatsapp/graph.module.js';
import { TranscribeFailedHandler, TranscribeHandler, TranslateMessageHandler, TranslateTrigger } from './transcribe.handler.js';
import { TranslationService } from './translation.service.js';

@Module({
  imports: [AiModule, GraphModule],
  // The failed-queue handler registers first: its queue is the dead letter queue of the other.
  providers: [TranslationService, TranscribeFailedHandler, TranscribeHandler, TranslateMessageHandler, TranslateTrigger],
  exports: [TranslationService, TranscribeHandler],
})
export class TranscriptionModule {}
