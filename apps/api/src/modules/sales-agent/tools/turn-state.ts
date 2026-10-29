import type { RecapPayload } from '../../orders/order-draft.service.js';
import type { Menu } from '../menus/menus.js';
import type { SalesContext } from '../context/sales-context.service.js';

export interface PendingMedia {
  kind: 'photo' | 'video';
  variantId: string;
  productId: string;
  productName: string;
  variantLabel: string;
  /** Storage path of the file in the shop's media. */
  path: string;
}

export interface ToolCallRecord {
  name: string;
  input: unknown;
  output: unknown;
}

/**
 * What happens during one turn of the agent, shared by its tools: the calls made (for the journal and « Pourquoi cette
 * réponse »), what is to be sent with the reply (photos, the order summary), what was escalated, and the amounts the server
 * produced — the only amounts the pre-send check lets the reply quote.
 */
export class TurnState {
  readonly calls: ToolCallRecord[] = [];
  readonly media: PendingMedia[] = [];
  recap: RecapPayload | null = null;
  escalation: { id: string; reason: string } | null = null;
  handoff: { id: string; kind: string } | null = null;
  submittedOrder: { number: number } | null = null;
  /** Clickable choices sent after the reply (built by the server from the catalog). */
  menu: Menu | null = null;
  /** Amounts in dirhams that a tool returned this turn. */
  readonly amounts = new Set<number>();

  constructor(
    readonly shopId: string,
    readonly conversationId: string,
    readonly context: SalesContext,
    /** The shop's local date, which decides the running offers. */
    readonly today: string,
  ) {}

  /** Keeps every number the tool returned under a key ending in `Dh` (a price, a fee, a total). */
  collectAmounts(value: unknown): void {
    if (Array.isArray(value)) {
      value.forEach((item) => this.collectAmounts(item));
    } else if (value && typeof value === 'object') {
      for (const [key, item] of Object.entries(value)) {
        if (key.endsWith('Dh') && typeof item === 'number' && Number.isFinite(item)) this.amounts.add(item);
        else this.collectAmounts(item);
      }
    }
  }
}
