import { z } from 'zod';
import { recapLeadPhrase } from '../checks/waiting-message.js';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

export const requestConfirmation = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'request_confirmation',
    "Quand la commande est complète (articles, nom, téléphone, ville, adresse) : prépare le récapitulatif (articles, livraison, total, adresse) écrit par le serveur, qui part avec ta réponse. Ne recopie PAS les montants dans ton texte.",
    z.object({ question: z.string().min(1).max(200).describe('La question de confirmation, courte, dans la langue de la cliente, sans aucun chiffre (ex. « Wach nconfirmi lik ? »)') }),
    async ({ question }) => {
      const draft = await deps.orders.currentDraft(deps.database.db, state.shopId, state.conversationId);
      if (!draft) return { ok: false, error: 'no_draft', next: "crée d'abord la commande avec upsert_order_draft" };
      if (draft.missing.length > 0) return { ok: false, error: 'incomplete', missing: draft.missing, next: 'demande la prochaine information manquante' };
      state.recap = await deps.orders.recapFor(deps.database.db, draft, question.trim(), state.shopId);
      return { ok: true, recapQueued: true, totalDh: draft.totalDh, next: `réponds exactement par cette phrase, sans rien changer : « ${recapLeadPhrase(state.context.languageTexts, state.context.conversation.language)} » ; le récapitulatif et sa question partent automatiquement` };
    },
  );
