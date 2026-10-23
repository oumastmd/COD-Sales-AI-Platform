import { z } from 'zod';

export const statusItem = z.looseObject({
  id: z.string().min(1),
  status: z.enum(['sent', 'delivered', 'read', 'failed']),
  timestamp: z.string().regex(/^[0-9]+$/).optional(),
  pricing: z.looseObject({ billable: z.boolean().optional(), category: z.string().optional(), pricing_model: z.string().optional(), type: z.string().optional() }).optional(),
  errors: z.array(z.looseObject({ code: z.number().optional(), title: z.string().optional(), message: z.string().optional() })).optional(),
});
export type StatusItem = z.infer<typeof statusItem>;

type Delivery = 'sent' | 'delivered' | 'read' | 'failed';

const RANK: Record<Delivery, number> = { failed: 0, sent: 1, delivered: 2, read: 3 };

/**
 * Whether a status webhook may change a message from `current` to `incoming`. Webhooks arrive out of order and twice: an older
 * status never overwrites a newer one. A failure only counts while nothing better is known; any later delivery evidence wins.
 */
export function shouldApplyStatus(current: Delivery | null, incoming: Delivery): boolean {
  if (current === null) return true;
  if (current === 'failed') return incoming === 'delivered' || incoming === 'read';
  if (incoming === 'failed') return current === 'sent';
  return RANK[incoming] > RANK[current];
}
