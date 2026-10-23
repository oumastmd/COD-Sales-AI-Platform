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
