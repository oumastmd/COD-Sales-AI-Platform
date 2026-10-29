import type { ToolSet } from 'ai';
import { checkStock } from './check-stock.js';
import { computeTotal } from './compute-total.js';
import { confirmOrder } from './confirm-order.js';
import { LARGE_CATALOG_PRODUCTS } from '../context/fixed-part.js';
import { escalate } from './escalate.js';
import { getDeliveryFee } from './get-delivery-fee.js';
import { getOrderStatus } from './get-order-status.js';
import { handoffToHuman } from './handoff-to-human.js';
import { negotiate } from './negotiate.js';
import { searchProducts } from './search-products.js';
import { requestConfirmation } from './request-confirmation.js';
import { sendMedia } from './send-media.js';
import { showMenu } from './show-menu.js';
import type { ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';
import { upsertOrderDraft } from './upsert-order-draft.js';

/** The tools of one turn, bound to its state. The model has nothing else to act with. */
export function buildTools(deps: ToolDeps, state: TurnState): ToolSet {
  const large = state.context.catalog.products.length > LARGE_CATALOG_PRODUCTS;
  return {
    ...(large ? { search_products: searchProducts(deps, state) } : {}),
    check_stock: checkStock(deps, state),
    get_delivery_fee: getDeliveryFee(deps, state),
    compute_total: computeTotal(deps, state),
    negotiate: negotiate(deps, state),
    get_order_status: getOrderStatus(deps, state),
    send_media: sendMedia(deps, state),
    ...(state.context.quickReplies ? { show_menu: showMenu(deps, state) } : {}),
    upsert_order_draft: upsertOrderDraft(deps, state),
    request_confirmation: requestConfirmation(deps, state),
    confirm_order: confirmOrder(deps, state),
    escalate: escalate(deps, state),
    handoff_to_human: handoffToHuman(deps, state),
  };
}

export type { ToolDeps } from './tool-kit.js';
export { TurnState } from './turn-state.js';
