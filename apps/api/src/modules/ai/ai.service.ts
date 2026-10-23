import { Inject, Injectable } from '@nestjs/common';
import { embedMany, generateText, transcribe, type LanguageModelUsage } from 'ai';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';
import { DatabaseService } from '../../database/database.service.js';
import { AiProvider } from './ai-provider.js';
import { AiRunsService } from './ai-runs.service.js';
import { AiNotConfiguredError, BudgetExceededError, costUsd, DEFAULT_AI_PRICES, type AiPrice, type AiUsage } from './ai-pricing.js';
import { BudgetService } from './budget.service.js';

export interface AiContext {
  shopId: string;
  conversationId?: string | null;
  /** A sandbox call costs money but is not counted in the shop's costs, and the budget does not stop it. */
  sandbox?: boolean;
}

/** A call that has not answered by then is abandoned (and retried by the job): a stalled connection must not hold a conversation. */
const CHAT_TIMEOUT_MS = 60_000;
const TRANSCRIBE_TIMEOUT_MS = 60_000;
const EMBED_TIMEOUT_MS = 20_000;

export type GenerateTextParams = Omit<Parameters<typeof generateText>[0], 'model'>;

export interface Metered<T> {
  value: T;
  model: string;
  usage: AiUsage;
  costDh: number;
  durationMs: number;
}

/** Tokens as the SDK reports them → ours. `cacheReadTokens` is the part of the input that came from OpenAI's cache. */
export function usageOf(usage: LanguageModelUsage): AiUsage {
  return {
    inputTokens: usage.inputTokens ?? 0,
    cachedInputTokens: usage.inputTokenDetails.cacheReadTokens ?? 0,
    outputTokens: usage.outputTokens ?? 0,
  };
}

/**
 * The single door to the AI models. Before a call it checks the month's budget; after it, it works out the real cost from
 * the tokens used. It does not write the journal for a chat call: the agent does, once its answer is checked (`AiRunsService`),
 * because a run is append-only and carries the result of the check. Embeddings and transcriptions are single calls: they are
 * recorded here.
 */
@Injectable()
export class AiService {
  constructor(
    @Inject(ENV) private readonly env: Env,
    private readonly provider: AiProvider,
    private readonly budget: BudgetService,
    private readonly database: DatabaseService,
    private readonly runs: AiRunsService,
  ) {}

  /** Throws `BudgetExceededError` when the month's budget is used up; the agent then stops answering and escalates. */
  async assertBudget(context: AiContext): Promise<void> {
    if (context.sandbox) return;
    const status = await this.budget.status(this.database.db, context.shopId);
    if (status.state === 'exceeded') throw new BudgetExceededError(context.shopId, status.spentDh, status.budgetDh);
  }

  /** Cost in dirhams of a usage, from the price table. Refuses when the price or the exchange rate is unknown: never guessed. */
  costDh(model: string, usage: AiUsage): number {
    if (this.env.USD_TO_DH === undefined) throw new AiNotConfiguredError('USD_TO_DH is missing');
    const price: AiPrice | undefined = this.env.AI_PRICES_USD?.[model] ?? DEFAULT_AI_PRICES[model];
    if (!price) throw new AiNotConfiguredError(`no price for the model ${model} (set AI_PRICES_USD)`);
    return costUsd(price, usage) * this.env.USD_TO_DH;
  }

  get models(): { chat: string; transcription: string; embedding: string } {
    return this.provider.models;
  }

  /** One chat call with tools (a few steps). The caller records the run. */
  async generateText(context: AiContext, params: GenerateTextParams): Promise<Metered<Awaited<ReturnType<typeof generateText>>>> {
    await this.assertBudget(context);
    const model = this.provider.models.chat;
    const started = performance.now();
    const result = await generateText({ abortSignal: AbortSignal.timeout(CHAT_TIMEOUT_MS), ...params, model: this.provider.languageModel() } as Parameters<typeof generateText>[0]);
    const usage = usageOf(result.totalUsage);
    return { value: result, model, usage, costDh: this.costDh(model, usage), durationMs: performance.now() - started };
  }

  /** Vectors of some texts, in order. Recorded in the journal as one `embedding` run. */
  async embed(context: AiContext, values: string[]): Promise<Metered<number[][]>> {
    await this.assertBudget(context);
    const model = this.provider.models.embedding;
    const started = performance.now();
    const result = await embedMany({ model: this.provider.embeddingModel(), values, abortSignal: AbortSignal.timeout(EMBED_TIMEOUT_MS) });
    const usage: AiUsage = { inputTokens: result.usage.tokens, cachedInputTokens: 0, outputTokens: 0 };
    const metered = { value: result.embeddings, model, usage, costDh: this.costDh(model, usage), durationMs: performance.now() - started };
    await this.runs.record({ ...context, purpose: 'embedding', model, usage, costDh: metered.costDh, durationMs: metered.durationMs });
    return metered;
  }

  /**
   * Speech to text. The price is per minute of audio; when the provider does not say how long it was, the length is
   * estimated from the size of the file (a voice note is about 4 KB per second) rather than counted as free. Recorded in the
   * journal as one `transcription` run.
   */
  async transcribe(context: AiContext, audio: Buffer, options: { hint?: string } = {}): Promise<Metered<{ text: string; durationSeconds: number | undefined }>> {
    await this.assertBudget(context);
    const model = this.provider.models.transcription;
    const started = performance.now();
    const result = await transcribe({
      model: this.provider.transcriptionModel(),
      audio,
      abortSignal: AbortSignal.timeout(TRANSCRIBE_TIMEOUT_MS),
      ...(options.hint ? { providerOptions: { openai: { prompt: options.hint } } } : {}),
    });
    const usage: AiUsage = { inputTokens: 0, cachedInputTokens: 0, outputTokens: 0, audioSeconds: result.durationInSeconds ?? Math.max(1, audio.length / 4000) };
    const metered = { value: { text: result.text, durationSeconds: result.durationInSeconds }, model, usage, costDh: this.costDh(model, usage), durationMs: performance.now() - started };
    await this.runs.record({ ...context, purpose: 'transcription', model, usage, costDh: metered.costDh, durationMs: metered.durationMs });
    return metered;
  }
}
