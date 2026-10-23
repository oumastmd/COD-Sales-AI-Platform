import { describe, expect, it } from 'vitest';
import type { OrderStatus } from '../../database/types.js';
import { ORDER_TRANSITIONS, canTransition } from './order-state-machine.js';

const STATUSES = Object.keys(ORDER_TRANSITIONS) as OrderStatus[];

// Every allowed change, written out: adding or removing one means changing this list on purpose.
const ALLOWED: Array<[OrderStatus, OrderStatus]> = [
  ['new', 'to_validate'], ['new', 'cancelled'], ['new', 'duplicate'],
  ['to_validate', 'confirmed'], ['to_validate', 'cancelled'], ['to_validate', 'duplicate'],
  ['confirmed', 'preparing'], ['confirmed', 'postponed'], ['confirmed', 'cancelled'],
  ['preparing', 'shipped'], ['preparing', 'postponed'], ['preparing', 'cancelled'],
  ['shipped', 'delivered'], ['shipped', 'unreachable'], ['shipped', 'postponed'], ['shipped', 'returned'],
  ['delivered', 'paid'], ['delivered', 'returned'],
  ['unreachable', 'shipped'], ['unreachable', 'postponed'], ['unreachable', 'cancelled'], ['unreachable', 'returned'],
  ['postponed', 'confirmed'], ['postponed', 'preparing'], ['postponed', 'shipped'], ['postponed', 'cancelled'],
  ['cancelled', 'to_validate'],
  ['duplicate', 'new'], ['duplicate', 'cancelled'],
];

describe('order state machine', () => {
  it('knows the 12 statuses', () => {
    expect(STATUSES).toHaveLength(12);
  });

  it.each(ALLOWED)('allows %s → %s', (from, to) => {
    expect(canTransition(from, to)).toBe(true);
  });

  it('allows nothing else', () => {
    const forbidden = STATUSES.flatMap((from) => STATUSES.filter((to) => !ALLOWED.some(([a, b]) => a === from && b === to)).map((to) => [from, to] as const));
    expect(forbidden.length + ALLOWED.length).toBe(144);
    for (const [from, to] of forbidden) expect(canTransition(from, to), `${from} → ${to}`).toBe(false);
  });

  it('never skips a step of the normal path', () => {
    expect(canTransition('new', 'shipped')).toBe(false);
    expect(canTransition('to_validate', 'preparing')).toBe(false);
    expect(canTransition('confirmed', 'delivered')).toBe(false);
  });

  it('never moves backwards from paid or returned, and never stays in place', () => {
    expect(ORDER_TRANSITIONS.paid).toEqual([]);
    expect(ORDER_TRANSITIONS.returned).toEqual([]);
    for (const status of STATUSES) expect(canTransition(status, status)).toBe(false);
  });
});
