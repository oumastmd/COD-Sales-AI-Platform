import { describe, expect, it } from 'vitest';
import { addUsage, costUsd, DEFAULT_AI_PRICES } from './ai-pricing.js';

describe('AI cost', () => {
  const price = DEFAULT_AI_PRICES['gpt-4o-mini']!;

  it('bills cached tokens at the cached price', () => {
    // 10 000 input of which 8 000 cached, 500 output.
    const usd = costUsd(price, { inputTokens: 10_000, cachedInputTokens: 8_000, outputTokens: 500 });
    expect(usd).toBeCloseTo((2_000 * 0.15 + 8_000 * 0.075 + 500 * 0.6) / 1_000_000, 10);
  });

  it('bills cached tokens at the normal price when the model has no cached price', () => {
    expect(costUsd({ input: 1 }, { inputTokens: 1_000_000, cachedInputTokens: 500_000, outputTokens: 0 })).toBeCloseTo(1, 10);
  });

  it('bills audio by the minute', () => {
    expect(costUsd(DEFAULT_AI_PRICES['gpt-4o-mini-transcribe']!, { inputTokens: 0, cachedInputTokens: 0, outputTokens: 0, audioSeconds: 90 })).toBeCloseTo(0.0045, 10);
  });

  it('adds usages', () => {
    const sum = addUsage({ inputTokens: 1, cachedInputTokens: 1, outputTokens: 2 }, { inputTokens: 3, cachedInputTokens: 0, outputTokens: 4, audioSeconds: 5 });
    expect(sum).toEqual({ inputTokens: 4, cachedInputTokens: 1, outputTokens: 6, audioSeconds: 5 });
  });
});
