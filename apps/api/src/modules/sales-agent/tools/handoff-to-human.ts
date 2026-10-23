import { z } from 'zod';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

export const handoffToHuman = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'handoff_to_human',
    "Échange, retour, réclamation ou cliente en colère : passe la conversation à la vendeuse (« À traiter par un humain »). Ne promets ni remboursement, ni échange, ni délai ; dis seulement que la vendeuse va s'en occuper.",
    z.object({
      kind: z.enum(['complaint', 'exchange', 'return']),
      summary: z.string().min(1).max(1000).describe('Ce que veut la cliente, en français'),
      ai_said: z.string().max(1000).optional().describe('Ce que tu lui as déjà dit'),
    }),
    async (input) => {
      const result = await deps.escalations.routeToHuman({ shopId: state.shopId, conversationId: state.conversationId, kind: input.kind, summary: input.summary, aiSaid: input.ai_said });
      state.handoff = { id: result.id, kind: input.kind };
      return { ok: true, id: result.id, next: 'écris un court message : la vendeuse va s\'en occuper, sans aucune promesse' };
    },
  );
