import { describe, expect, it } from 'vitest';
import { normalizeMoroccanPhone } from './phone.js';

describe('Moroccan phone numbers', () => {
  it.each(['0661248810', '06 61 24 88 10', '+212 661-248810', '00212661248810', '212661248810', '06.61.24.88.10'])('reads %s', (input) => {
    expect(normalizeMoroccanPhone(input)).toBe('+212661248810');
  });
  it('accepts a landline', () => {
    expect(normalizeMoroccanPhone('0528 22 33 44')).toBe('+212528223344');
  });
  it.each(['', '12345', '0861248810', '066124881', '06612488100', '+33 6 12 34 56 78', 'zero six'])('refuses %s', (input) => {
    expect(normalizeMoroccanPhone(input)).toBeNull();
  });
});
