import { createOpenAI } from '@ai-sdk/openai';
import type { EmbeddingModel, LanguageModel, TranscriptionModel } from 'ai';
import { Inject, Injectable } from '@nestjs/common';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';
import { AiNotConfiguredError } from './ai-pricing.js';

/**
 * The only place that knows OpenAI. Tests replace this class with one that returns the SDK's fake models; changing the
 * provider later (D-09) means changing this file only.
 */
@Injectable()
export class AiProvider {
  constructor(@Inject(ENV) private readonly env: Env) {}

  get models() {
    return { chat: this.env.AI_MODEL, transcription: this.env.AI_TRANSCRIBE_MODEL, embedding: this.env.AI_EMBEDDING_MODEL };
  }

  languageModel(): LanguageModel {
    return this.openai().chat(this.models.chat);
  }

  embeddingModel(): EmbeddingModel {
    return this.openai().embedding(this.models.embedding);
  }

  transcriptionModel(): TranscriptionModel {
    return this.openai().transcription(this.models.transcription);
  }

  private openai() {
    if (!this.env.OPENAI_API_KEY) throw new AiNotConfiguredError('OPENAI_API_KEY is missing');
    return createOpenAI({ apiKey: this.env.OPENAI_API_KEY });
  }
}
