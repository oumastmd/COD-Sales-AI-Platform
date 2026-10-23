import { describe, expect, it } from 'vitest';
import { editDistance, normalizeText } from './normalize.js';

describe('normalizeText', () => {
  it('ignores case, accents and signs', () => {
    expect(normalizeText('  Fès,  FAS!! ')).toBe('fes fas');
    expect(normalizeText('Agadîr')).toBe('agadir');
  });
  it('writes Arabic the way customers type it', () => {
    expect(normalizeText('أكادير')).toBe(normalizeText('اكادير'));
    expect(normalizeText('طَنْجَة')).toBe(normalizeText('طنجه'));
  });
  it('turns Arabic-Indic digits into digits', () => {
    expect(normalizeText('١٢٩ درهم')).toBe('129 درهم');
    expect(normalizeText('۱۲۹')).toBe('129');
  });
});

describe('editDistance', () => {
  it('counts single-character changes', () => {
    expect(editDistance('agadir', 'agadir')).toBe(0);
    expect(editDistance('agadr', 'agadir')).toBe(1);
    expect(editDistance('marakech', 'marrakech')).toBe(1);
    expect(editDistance('rabat', 'tanger')).toBeGreaterThan(2);
  });
});
