import { z } from 'zod';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

export const escalate = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'escalate',
    "Pose une question à la vendeuse quand tu ne sais pas (reason unknown) ou quand la ville n'est pas dans le tableau ou pas desservie (reason city). Ensuite, écris à la cliente un court message d'attente dans sa langue (« je vérifie et je reviens vers vous »), sans rien promettre.",
    z.object({
      reason: z.enum(['unknown', 'city']),
      customer_words: z.string().min(1).max(1000).describe('Ce que la cliente a écrit, tel quel'),
      question_fr: z.string().min(1).max(1000).describe('La question posée à la vendeuse, en français clair'),
      translation_fr: z.string().max(1000).optional().describe('Traduction française des mots de la cliente, si elle n\'écrit pas en français'),
      city: z.string().max(80).optional().describe('reason city : la ville demandée'),
    }),
    async (input) => {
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
