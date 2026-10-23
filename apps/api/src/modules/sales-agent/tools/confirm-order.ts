import { z } from 'zod';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

export const confirmOrder = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'confirm_order',
    "À appeler UNIQUEMENT quand la cliente vient de répondre « oui » au récapitulatif déjà envoyé. Envoie la commande à la vendeuse (statut « À valider »). Refusé si le récapitulatif n'a pas été envoyé tel quel et suivi d'une réponse de la cliente.",
    z.object({}),
    async () => {
      if (state.recap) return { ok: false, error: 'not_confirmed', reason: 'recap_not_sent_yet', next: 'le récapitulatif part avec cette réponse : attends le « oui » de la cliente' };
      const result = await deps.orders.submitForValidation(state.shopId, state.conversationId);
      if (!result.ok) return result;
      state.submittedOrder = { number: result.order.number };
      return { ok: true, orderNumber: result.order.number, status: 'to_validate', next: 'remercie-la et dis que la boutique la contactera pour confirmer la livraison' };
    },
  );
