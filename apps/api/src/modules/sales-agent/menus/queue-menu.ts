import type { ToolDeps } from '../tools/tool-kit.js';
import type { TurnState } from '../tools/turn-state.js';
import type { Menu } from './menus.js';

const MAX_MEDIA_PER_TURN = 3;

/** Puts the menu on the turn, with its photos (the files that exist) before it. */
export async function queueMenu(deps: Pick<ToolDeps, 'database' | 'catalogs'>, state: TurnState, menu: Menu): Promise<void> {
  state.menu = menu;
  for (const variantId of menu.photoVariantIds ?? []) {
    if (state.media.length >= MAX_MEDIA_PER_TURN) break;
    const media = await deps.catalogs.mediaOf(deps.database.db, state.shopId, variantId);
    if (!media?.photoPath || state.media.some((m) => m.path === media.photoPath)) continue;
    state.media.push({ kind: 'photo', variantId, productId: media.productId, productName: media.productName, variantLabel: media.variantLabel, path: media.photoPath });
  }
}
