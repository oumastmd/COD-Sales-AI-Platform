import { tool, type Tool } from 'ai';
import type { ZodType } from 'zod';
import { CatalogService } from '../../catalog/catalog.service.js';
import { DatabaseService } from '../../../database/database.service.js';
import { DeliveryService } from '../../delivery/delivery.service.js';
import { EscalationsService } from '../../escalations/escalations.service.js';
import { OrderDraftService } from '../../orders/order-draft.service.js';
import type { TurnState } from './turn-state.js';

/** The commands of the modules that the tools call. A tool touches nothing else: no database access of its own. */
export interface ToolDeps {
  database: DatabaseService;
  catalogs: CatalogService;
  delivery: DeliveryService;
  orders: OrderDraftService;
  escalations: EscalationsService;
}

/**
 * Declares a tool. Whatever it does is logged in the turn (name, input, output), and the amounts in its output become the
 * amounts the reply may quote. A tool answers its mistakes with `{ ok: false, error }` so the model can correct itself.
 */
export function defineTool<Input>(state: TurnState, name: string, description: string, inputSchema: ZodType<Input>, run: (input: Input) => Promise<object>): Tool {
  return tool({
    description,
    inputSchema,
    execute: async (input: Input) => {
      const output = await run(input);
      state.calls.push({ name, input, output });
      state.collectAmounts(output);
      return output;
    },
  } as never);
}

/** Lower case, no accents or Arabic marks, letters and digits only: « Dar Lbida », « دار البيضاء », « casa » compare on this. */
export function plainWords(text: string): string {
  return text
    .normalize('NFKD')
    .replace(/[̀-ًͯ-ٰٟـ]/g, '')
    .replace(/[أإآٱ]/g, 'ا')
    .toLowerCase()
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}

/**
 * Did the customer herself give this city? The model must never choose one (seen: « livraison à Casablanca » quoted to a customer
 * who had named no city). It counts when it is in what she wrote, in a voice note of hers, or in her record from an earlier order.
 * `names` are the spellings to look for: what the model passed, and the city's name and aliases once the table recognised it.
 */
export async function cityWasGiven(deps: ToolDeps, state: TurnState, names: string[]): Promise<boolean> {
  const rows = await deps.database.db
    .selectFrom('messages')
    .select(['body', 'transcript'])
    .where('shop_id', '=', state.shopId)
    .where('conversation_id', '=', state.conversationId)
    .where('sender', '=', 'customer')
    .orderBy('created_at', 'desc')
    .limit(40)
    .execute();
  const customer = await deps.database.db
    .selectFrom('conversations')
    .innerJoin('customers', (join) => join.onRef('customers.id', '=', 'conversations.customer_id').onRef('customers.shop_id', '=', 'conversations.shop_id'))
    .select('customers.city')
    .where('conversations.id', '=', state.conversationId)
    .where('conversations.shop_id', '=', state.shopId)
    .executeTakeFirst();
  const haystack = ` ${plainWords([...rows.flatMap((r) => [r.body ?? '', r.transcript ?? '']), customer?.city ?? ''].join(' '))} `;
  return names.map(plainWords).filter((n) => n.length >= 2).some((n) => haystack.includes(` ${n} `) || haystack.includes(n));
}

export const CITY_NOT_GIVEN = { ok: false, error: 'city_not_given', next: "elle n'a pas encore donné sa ville : demande-la (ne devine jamais), puis seulement donne la livraison" } as const;
