import { z } from 'zod';
import { loadCustomerOrders } from '../context/customer-orders.js';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

export const getOrderStatus = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'get_order_status',
    "Où en est une commande de CETTE cliente : état, total, livreur, dates. À appeler quand elle demande où est sa commande, si elle est expédiée ou confirmée, ou quand elle donne un numéro de commande. Sans numéro, donne ses dernières commandes. Une commande d'une autre personne n'est jamais trouvée.",
    z.object({ order_number: z.number().int().positive().optional().describe('Le numéro de commande, si elle le donne') }),
    async ({ order_number }) => {
      const shop = await deps.database.db.selectFrom('shops').select('timezone').where('id', '=', state.shopId).executeTakeFirstOrThrow();
      const orders = await loadCustomerOrders(deps.database.db, state.shopId, state.context.conversation.customerId, {
        sandbox: state.context.conversation.sandbox,
        timeZone: shop.timezone,
        ...(order_number !== undefined ? { orderNumber: order_number, limit: 1 } : { limit: 3 }),
      });
      if (orders.length === 0) {
        return {
          ok: false,
          error: 'order_not_found',
          next: order_number !== undefined
            ? "aucune commande à ce numéro pour cette conversation : dis-le simplement, demande-lui de revérifier le numéro (celui qu'elle a reçu par message) ; ne confirme rien"
            : "elle n'a encore passé aucune commande : propose-lui de commander",
        };
      }
      return { ok: true, orders };
    },
  );
