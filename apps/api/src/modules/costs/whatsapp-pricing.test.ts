import { describe, expect, it } from 'vitest';
import { messageCostDh } from './whatsapp-pricing.js';

const rates = { usd: { marketing: 0.05, utility: 0.01 }, usdToDh: 10 };

describe('messageCostDh', () => {
  it('is free when not billable or a service message', () => {
    expect(messageCostDh({ billable: false, category: 'marketing' }, rates)).toBe(0);
    expect(messageCostDh({ billable: true, category: 'service' }, rates)).toBe(0);
    expect(messageCostDh({ billable: false, category: undefined }, { usd: undefined, usdToDh: undefined })).toBe(0);
  });
  it('multiplies the price of the category by the exchange rate', () => {
    expect(messageCostDh({ billable: true, category: 'marketing' }, rates)).toBe(0.5);
    expect(messageCostDh({ billable: true, category: 'utility' }, { usd: { utility: 0.0123 }, usdToDh: 9.87 })).toBe(0.12140);
  });
  it('does not guess when the price or the rate is missing', () => {
    expect(messageCostDh({ billable: true, category: 'authentication' }, rates)).toBeNull();
    expect(messageCostDh({ billable: true, category: 'marketing' }, { usd: rates.usd, usdToDh: undefined })).toBeNull();
    expect(messageCostDh({ billable: true, category: undefined }, rates)).toBeNull();
  });
});
