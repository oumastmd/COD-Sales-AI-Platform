import { z } from 'zod';
import { buildMenu } from '../menus/menu-builder.js';
import { queueMenu } from '../menus/queue-menu.js';
import { defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

export const showMenu = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'show_menu',
    "Ajoute sous ta réponse un menu cliquable construit par le serveur à partir du catalogue (noms et prix exacts) : main (offres, produits, vendeur), offers (offres en cours et packs), categories, category (ref = nom ou début d'id de la catégorie), product (ref = p_… ou v_…), pack (ref = pk_…). Un seul menu par tour. Ta réponse reste courte : le menu montre les choix.",
    z.object({ menu: z.enum(['main', 'offers', 'categories', 'category', 'product', 'pack']), ref: z.string().max(80).optional() }),
    async ({ menu, ref }) => {
      if (!state.context.quickReplies) return { ok: false, error: 'menus_off', next: 'les menus cliquables sont désactivés : présente les choix dans ta phrase' };
      const built = await buildMenu(deps.database.db, state.shopId, state.context.catalog, menu, ref);
      if (!built) return { ok: false, error: 'nothing_to_show', next: "rien à montrer pour ce menu : réponds par une phrase" };
      await queueMenu(deps, state, built);
      return { ok: true, shown: built.choices.items.map((i) => i.title), note: 'Le menu part après ta réponse : ne recopie pas ses choix dans ton texte.' };
    },
  );
