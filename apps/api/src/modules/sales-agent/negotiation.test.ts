import { describe, expect, it } from 'vitest';
import { decideConcession } from './negotiation.js';

const decide = (round: number, currentPercent: number, askedPercent: number | null = null, maxPercent = 10) => decideConcession({ maxPercent, currentPercent, round, askedPercent });

describe('how the shop haggles', () => {
  it('resists the first push without conceding anything', () => {
    expect(decide(0, 0)).toEqual({ kind: 'resist' });
    expect(decide(0, 0, 20)).toEqual({ kind: 'resist' });
  });

  it('then concedes by steps of the limit: 40 %, 70 %, 100 %', () => {
    expect(decide(1, 0)).toEqual({ kind: 'concede', percent: 4, atLimit: false });
    expect(decide(2, 4)).toEqual({ kind: 'concede', percent: 7, atLimit: false });
    expect(decide(3, 7)).toEqual({ kind: 'concede', percent: 10, atLimit: true });
  });

  it('never gives more than she asks for', () => {
    expect(decide(1, 0, 2)).toEqual({ kind: 'concede', percent: 2, atLimit: false });
    expect(decide(3, 7, 8)).toEqual({ kind: 'concede', percent: 8, atLimit: false });
  });

  it('holds when she asks for what she already has', () => {
    expect(decide(2, 7, 5)).toEqual({ kind: 'hold', percent: 7 });
    expect(decide(2, 7, 7)).toEqual({ kind: 'hold', percent: 7 });
  });

  it('asks the seller once the limit is reached and she wants more', () => {
    expect(decide(4, 10, 15)).toEqual({ kind: 'ask_seller' });
    expect(decide(5, 10)).toEqual({ kind: 'ask_seller' });
  });

  it('keeps a firm price firm, then lets the seller decide', () => {
    expect(decide(0, 0, null, 0)).toEqual({ kind: 'firm' });
    expect(decide(1, 0, 10, 0)).toEqual({ kind: 'firm' });
    expect(decide(2, 0, 10, 0)).toEqual({ kind: 'ask_seller' });
  });

  it('never goes below what was already granted, even if the seller lowered the limit', () => {
    expect(decide(2, 12, null, 10)).toEqual({ kind: 'ask_seller' });
  });
});
