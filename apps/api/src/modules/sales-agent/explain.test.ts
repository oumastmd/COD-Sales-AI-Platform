import { describe, expect, it } from 'vitest';
import { why } from './explain.js';

describe('the codes of « Pourquoi cette réponse ? »', () => {
  it('is the code alone, or the code and its arguments', () => {
    expect(why('photo_sent')).toBe('photo_sent');
    expect(why('stock_checked', 'Bague Soleil', 'Doré · 54', 5, 1)).toBe('stock_checked|Bague Soleil|Doré · 54|5|1');
    expect(why('order_updated', 12, '')).toBe('order_updated|12|');
  });

  it('keeps a separator or a line break out of an argument, and writes nothing for a missing one', () => {
    expect(why('learned_used', 'a | b\nc')).toBe('learned_used|a b c');
    expect(why('stock_checked', 'Sac', undefined, null, 0)).toBe('stock_checked|Sac|||0');
  });
});
