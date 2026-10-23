import { z } from 'zod';
import { orderThanksPhrase } from '../checks/waiting-message.js';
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
      if (!result.ok) {
        const next: Record<string, string> = {
          no_draft: "il n'y a pas de commande en cours",
          incomplete: 'il manque des informations : demande-les à la cliente',
          no_recap: "le récapitulatif n'a pas encore été envoyé : appelle request_confirmation, puis attends son « oui »",
          recap_outdated: 'la commande a changé depuis le récapitulatif : appelle request_confirmation pour en envoyer un nouveau',
          no_answer: "la cliente n'a pas encore répondu au récapitulatif : attends son « oui »",
        };
        return { ...result, next: next['reason' in result ? result.reason : result.error] };
      }
      state.submittedOrder = { number: result.order.number };
      return { ok: true, orderNumber: result.order.number, status: 'to_validate', next: `réponds exactement par cette phrase, sans rien changer : « ${orderThanksPhrase(state.context.customerTexts, state.context.conversation.language)} »` };
    },
  );
