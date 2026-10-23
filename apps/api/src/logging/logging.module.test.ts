import { describe, expect, it } from 'vitest';
import { maskPhone } from './logging.module.js';

describe('maskPhone', () => {
  it('keeps the country code and the last two digits', () => {
    expect(maskPhone('212612345683')).toBe('+212 6•• •• •• 83');
    expect(maskPhone('+212 6 12 34 56 83')).toBe('+212 6•• •• •• 83');
  });
  it('hides a short number entirely', () => {
    expect(maskPhone('12345')).toBe('•••••');
  });
});
