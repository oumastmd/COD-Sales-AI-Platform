import type { OrderStatus } from '../../database/types.js';

/**
 * The only status changes an order may make. Normal path: new → to_validate → confirmed → preparing → shipped → delivered →
 * paid. A step is never skipped (no shipping without confirmation), and a paid or returned order never changes again.
 * The first of the exceptions is a way out of the normal path; the others bring the order back onto it.
 *
 * Written once here (T-15), used by every caller: the seller, the sales agent and the supervisor.
 */
export const ORDER_TRANSITIONS: Readonly<Record<OrderStatus, readonly OrderStatus[]>> = {
  new: ['to_validate', 'cancelled', 'duplicate'],
  to_validate: ['confirmed', 'cancelled', 'duplicate'],
  confirmed: ['preparing', 'postponed', 'cancelled'],
  preparing: ['shipped', 'postponed', 'cancelled'],
  shipped: ['delivered', 'unreachable', 'postponed', 'returned'],
  delivered: ['paid', 'returned'],
  paid: [],
  unreachable: ['shipped', 'postponed', 'cancelled', 'returned'],
  postponed: ['confirmed', 'preparing', 'shipped', 'cancelled'],
  cancelled: ['to_validate'],
  returned: [],
  duplicate: ['new', 'cancelled'],
};

export function canTransition(from: OrderStatus, to: OrderStatus): boolean {
  return ORDER_TRANSITIONS[from].includes(to);
}
