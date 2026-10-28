import { z } from 'zod';
import { productRef, resolveRef } from '../../catalog/refs.js';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

const MAX_MEDIA_PER_TURN = 3;

export const sendMedia = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'send_media',
    "Envoie à la personne la vraie photo d'une variante (v_), d'un produit (p_ : la photo de sa première variante qui en a une) ou d'un pack (pk_ : la photo de chaque produit du pack), ou la vidéo du produit si elle hésite encore. Si le fichier n'existe pas, le dit : n'invente jamais une photo.",
    z.object({ variant: z.string().describe('Référence v_xxxxxxxx (variante), p_xxxxxxxx (produit) ou pk_xxxxxxxx (pack)'), kind: z.enum(['photo', 'video']).default('photo') }),
    async ({ variant, kind }) => {
      const db = deps.database.db;
      const catalog = await deps.catalogs.catalogFor(db, state.shopId, state.today);
      const wanted = variant.trim().toLowerCase();
      // A product or a pack has no photo of its own: the photo of a variant stands for it (seen 28/10/2026: « the photo of the
      // first pack » got « no photo », the packs exist and their jewels have photos).
      let variantIds: string[];
      const product = catalog.products.find((p) => productRef(p.id) === wanted || p.id === wanted);
      const resolved = product ? null : resolveRef(catalog, variant);
      if (product) {
        const first = product.variants.find((v) => v.hasPhoto) ?? product.variants[0];
        variantIds = first ? [first.id] : [];
      } else if (resolved?.kind === 'variant') {
        variantIds = [resolved.variant.id];
      } else if (resolved?.kind === 'pack') {
        const items = await db.selectFrom('pack_items').select('product_id').where('shop_id', '=', state.shopId).where('pack_id', '=', resolved.pack.id).execute();
        variantIds = items
          .map((i) => catalog.products.find((p) => p.id === i.product_id))
          .map((p) => p?.variants.find((v) => v.hasPhoto)?.id)
          .filter((id): id is string => id !== undefined);
      } else {
        return { ok: false, error: 'unknown_ref' };
      }
      let queued = 0;
      let alreadyQueued = false;
      for (const id of variantIds) {
        const media = await deps.catalogs.mediaOf(db, state.shopId, id);
        const path = kind === 'photo' ? media?.photoPath : media?.videoPath;
        if (!media || !path) continue;
        if (state.media.some((m) => m.path === path)) {
          alreadyQueued = true;
          continue;
        }
        if (state.media.length >= MAX_MEDIA_PER_TURN) break;
        state.media.push({ kind, variantId: id, productId: media.productId, productName: media.productName, variantLabel: media.variantLabel, path });
        queued++;
      }
      if (queued === 0 && alreadyQueued) return { ok: true, queued: true, alreadyQueued: true };
      if (queued === 0 && !state.media.length) return { ok: false, error: kind === 'photo' ? 'no_photo' : 'no_video', next: "dis simplement que tu n'as pas ce fichier pour l'instant, et décris le produit" };
      return { ok: true, queued: true, files: queued, note: 'Le fichier part avec ta réponse ; ne le décris pas en détail, propose la suite (prix, commande).' };
    },
  );
