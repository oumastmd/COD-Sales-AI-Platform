/** Price of a model in USD: per million tokens (`input`, `cachedInput`, `output`) or per minute of audio (`perMinute`). */
export interface AiPrice {
  input?: number;
  cachedInput?: number;
  output?: number;
  perMinute?: number;
}

/**
 * OpenAI's public prices when this was written (October 2026). They are a starting point: the real price list wins, and
 * `AI_PRICES_USD` overrides any line. A model that is in neither has no price and is refused (the budget could not hold).
 */
export const DEFAULT_AI_PRICES: Record<string, AiPrice> = {
  'gpt-4o-mini': { input: 0.15, cachedInput: 0.075, output: 0.6 },
  'text-embedding-3-small': { input: 0.02 },
  'gpt-4o-mini-transcribe': { perMinute: 0.003 },
};

export interface AiUsage {
  /** All input tokens, cached ones included. */
  inputTokens: number;
  cachedInputTokens: number;
  outputTokens: number;
  /** Audio length, for transcription. */
  audioSeconds?: number;
}

export const EMPTY_USAGE: AiUsage = { inputTokens: 0, cachedInputTokens: 0, outputTokens: 0 };

export function addUsage(a: AiUsage, b: AiUsage): AiUsage {
  return {
    inputTokens: a.inputTokens + b.inputTokens,
    cachedInputTokens: a.cachedInputTokens + b.cachedInputTokens,
    outputTokens: a.outputTokens + b.outputTokens,
    audioSeconds: a.audioSeconds === undefined && b.audioSeconds === undefined ? undefined : (a.audioSeconds ?? 0) + (b.audioSeconds ?? 0),
  };
}

/** Cost of a call in USD. A cached token is billed at the cached price (or the normal one if the model has none). */
export function costUsd(price: AiPrice, usage: AiUsage): number {
  const uncached = Math.max(0, usage.inputTokens - usage.cachedInputTokens);
  const input = price.input ?? 0;
  const tokens = (uncached * input + usage.cachedInputTokens * (price.cachedInput ?? input) + usage.outputTokens * (price.output ?? 0)) / 1_000_000;
  const audio = ((usage.audioSeconds ?? 0) / 60) * (price.perMinute ?? 0);
  return tokens + audio;
}

export class AiNotConfiguredError extends Error {
  constructor(reason: string) {
    super(`AI is not configured: ${reason}`);
    this.name = 'AiNotConfiguredError';
  }
}

export class BudgetExceededError extends Error {
  constructor(
    readonly shopId: string,
    readonly spentDh: number,
    readonly budgetDh: number,
  ) {
    super('The monthly budget is used up');
    this.name = 'BudgetExceededError';
  }
}
