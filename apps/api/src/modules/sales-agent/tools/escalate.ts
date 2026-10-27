import { z } from 'zod';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

export const escalate = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'escalate',
    "Pose une question à la vendeuse quand tu ne sais pas (reason unknown) ou quand la ville n'est pas dans le tableau ou pas desservie (reason city). Ensuite, écris à la cliente un court message d'attente en darija, en lettres arabes (« لحظة من فضلكم، غادي نتأكد ونرجع ليكم »), sans rien promettre.",
    z.object({
      reason: z.enum(['unknown', 'city']),
      customer_words: z.string().min(1).max(1000).describe('Ce que la cliente a écrit, tel quel'),
      question_fr: z.string().min(1).max(1000).describe('La question posée à la vendeuse, en français clair'),
      translation_fr: z.string().max(1000).optional().describe('Traduction française des mots de la cliente, si elle n\'écrit pas en français'),
      city: z.string().max(80).optional().describe('reason city : la ville demandée'),
    }),
    async (input) => {
      // A city of the table is never a question for the seller: give the model the tariff instead (validation 24/10/2026: « livraison
      // à Agadir ? » was sent to the seller although Agadir was in the table).
      const cityText = input.city ?? (input.reason === 'city' ? input.customer_words : undefined);
      if (input.reason === 'city' && cityText) {
        const match = await deps.delivery.resolveCity(deps.database.db, state.shopId, cityText);
        if (match.status === 'found') {
          return { ok: false, error: 'city_is_served', city: match.city.name, feeDh: match.city.feeDh, deliveryHours: match.city.deliveryHours, next: 'cette ville est dans le tableau : réponds avec ce tarif et ce délai, sans poser de question à la vendeuse' };
        }
      }
      const result = await deps.escalations.escalate({
        shopId: state.shopId,
        conversationId: state.conversationId,
        reason: input.reason,
        question: input.customer_words,
        questionFr: input.question_fr,
        questionTranslationFr: input.translation_fr,
        cityName: input.city,
      });
      state.escalation = { id: result.id, reason: input.reason };
      return { ok: true, id: result.id, next: "écris le message d'attente, sans montant, sans délai, sans promesse" };
    },
  );
