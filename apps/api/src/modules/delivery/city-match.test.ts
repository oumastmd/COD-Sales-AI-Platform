import { describe, expect, it } from 'vitest';
import { matchCity } from './city-match.js';
import type { DeliveryCity } from './delivery.service.js';

const city = (id: string, name: string, altNames: string[], feeDh: number, served = true): DeliveryCity => ({ id, name, altNames, feeDh, deliveryHours: 24, served });
const TABLE = [
  city('agadir', 'Agadir', ['agadir', 'gadir', 'أكادير'], 19),
  city('casa', 'Casablanca', ['casa', 'dar lbida', 'الدار البيضاء'], 35),
  city('marrakech', 'Marrakech', ['mraksh', 'marrakch', 'مراكش'], 30),
  city('rabat', 'Rabat', ['rbat', 'الرباط'], 35),
  city('fes', 'Fès', ['fes', 'fas', 'فاس'], 35),
  city('tanger', 'Tanger', ['tanja', 'tangier', 'طنجة'], 40),
  city('laayoune', 'Laâyoune', [], 60, false),
];
const found = (text: string) => {
  const match = matchCity(TABLE, text);
  return match.status === 'unknown' ? 'unknown' : `${match.status}:${match.city.id}`;
};

describe('matching the city a customer typed', () => {
  it('knows the name and its other spellings', () => {
    expect(found('Agadir')).toBe('found:agadir');
    expect(found('gadir')).toBe('found:agadir');
    expect(found('casa')).toBe('found:casa');
    expect(found('dar lbida')).toBe('found:casa');
  });
  it('knows Arabic, with or without the usual variants of the letters', () => {
    expect(found('اكادير')).toBe('found:agadir');
    expect(found('أكادير')).toBe('found:agadir');
    expect(found('الدار البيضاء')).toBe('found:casa');
    expect(found('طنجه')).toBe('found:tanger');
  });
  it('finds the city inside a sentence', () => {
    expect(found('ana saken f agadir hay salam')).toBe('found:agadir');
    expect(found('je suis à Fès')).toBe('found:fes');
  });
  it('forgives a common spelling mistake', () => {
    expect(found('agadr')).toBe('found:agadir');
    expect(found('marakech')).toBe('found:marrakech');
    expect(found('tangr')).toBe('found:tanger');
  });
  it('says so when the shop does not deliver there', () => {
    expect(found('laayoune')).toBe('not_served:laayoune');
  });
  it('is unknown for a city that is not in the table, and never guesses', () => {
    expect(found('Ouarzazate')).toBe('unknown');
    expect(found('Kenitra')).toBe('unknown');
    expect(found('')).toBe('unknown');
    expect(found('ra')).toBe('unknown');
  });
  it('is unknown when two cities fit equally well', () => {
    const twins = [city('a', 'Sale', ['sala'], 20), city('b', 'Sala', [], 30)];
    expect(matchCity(twins, 'sal').status).toBe('unknown');
  });
});
