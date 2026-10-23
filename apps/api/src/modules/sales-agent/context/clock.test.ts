import { describe, expect, it } from 'vitest';
import { isQuietTime, localClock } from './clock.js';

describe('shop clock', () => {
  it('gives the local date and time of the shop', () => {
    const clock = localClock(new Date('2026-10-23T14:30:00Z'), 'Asia/Tokyo');
    expect(clock.date).toBe('2026-10-23');
    expect(clock.time).toBe('23:30');
    expect(clock.label).toContain('vendredi 23 octobre 2026');
  });

  it('moves to the next local day after midnight', () => {
    expect(localClock(new Date('2026-10-23T15:30:00Z'), 'Asia/Tokyo').date).toBe('2026-10-24');
  });

  it('knows quiet hours that cross midnight', () => {
    expect(isQuietTime('23:30', '23:00', '08:00')).toBe(true);
    expect(isQuietTime('03:00', '23:00', '08:00')).toBe(true);
    expect(isQuietTime('08:00', '23:00', '08:00')).toBe(false);
    expect(isQuietTime('13:00', '23:00', '08:00')).toBe(false);
  });

  it('knows quiet hours inside a day, and an empty window', () => {
    expect(isQuietTime('13:30', '13:00', '14:00')).toBe(true);
    expect(isQuietTime('14:00', '13:00', '14:00')).toBe(false);
    expect(isQuietTime('10:00', '09:00', '09:00')).toBe(false);
  });
});
