export interface Pricing {
  billable: boolean | undefined;
  category: string | undefined;
}

export interface Rates {
  /** USD price of one message by Meta category (`marketing`, `utility`, `authentication`...). */
  usd: Record<string, number> | undefined;
  usdToDh: number | undefined;
}

/**
 * What a message cost in dirhams, from the `pricing` object of its status webhook.
 * - not billable, or a service message: 0 (inside the free window);
 * - billable with a known price and exchange rate: price × rate;
 * - billable but the price or the rate is not configured: `null` (unknown, never guessed).
 */
export function messageCostDh(pricing: Pricing, rates: Rates): number | null {
  if (pricing.billable === false || pricing.category === 'service') return 0;
  const usd = pricing.category ? rates.usd?.[pricing.category] : undefined;
  if (usd === undefined || rates.usdToDh === undefined) return null;
  return Math.round(usd * rates.usdToDh * 100_000) / 100_000;
}
