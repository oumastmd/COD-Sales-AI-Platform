import { z } from 'zod';
import { resolveRef } from '../../catalog/refs.js';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

const MAX_MEDIA_PER_TURN = 3;

export const sendMedia = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'send_media',
    "Envoie à la cliente la vraie photo d'une variante (ou la vidéo du produit si elle hésite encore). Si le fichier n'existe pas, le dit : n'invente jamais une photo.",
    z.object({ variant: z.string().describe('Référence v_xxxxxxxx de la variante'), kind: z.enum(['photo', 'video']).default('photo') }),
    async ({ variant, kind }) => {
      const catalog = await deps.catalogs.catalogFor(deps.database.db, state.shopId, state.today);
      const resolved = resolveRef(catalog, variant);
      if (resolved?.kind !== 'variant') return { ok: false, error: 'unknown_variant' };
      const media = await deps.catalogs.mediaOf(deps.database.db, state.shopId, resolved.variant.id);
      const path = kind === 'photo' ? media?.photoPath : media?.videoPath;
      if (!media || !path) return { ok: false, error: kind === 'photo' ? 'no_photo' : 'no_video', next: "dis simplement que tu n'as pas ce fichier pour l'instant" };
      if (state.media.some((m) => m.path === path)) return { ok: true, queued: true, alreadyQueued: true };
      if (state.media.length >= MAX_MEDIA_PER_TURN) return { ok: false, error: 'too_many_media' };
      state.media.push({ kind, variantId: resolved.variant.id, productId: media.productId, productName: media.productName, variantLabel: media.variantLabel, path });
      return { ok: true, queued: true, note: 'Le fichier part avec ta réponse ; ne le décris pas en détail.' };
    },
  );
