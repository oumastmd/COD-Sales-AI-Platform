import { pricesIn } from './checks/amounts.js';
import type { TurnDraft } from './sales-agent.service.js';

type Output = Record<string, unknown>;

/**
 * A line of « Pourquoi cette réponse ? » is a **code** the app writes in the seller's language: `code` or
 * `code|argument|argument`. Writing the sentence here would fix its language (it was French, and stayed French in the Arabic
 * app). The app also shows, as they are, the lines stored before the codes.
 */
export function why(code: string, ...args: (string | number | boolean | undefined | null)[]): string {
  const clean = args.map((a) => String(a ?? '').replace(/[|\s]+/g, ' ').trim());
  return clean.length > 0 ? `${code}|${clean.join('|')}` : code;
}

/**
 * « Pourquoi cette réponse ? »: the lines the seller reads under an AI message, from what really happened in the turn (the
 * tools called and what the server answered), never from what the model says about itself.
 */
export function whyLines(draft: TurnDraft): string[] {
  const lines: string[] = [];
  const products = new Set<string>();
  for (const call of draft.state.calls) {
    const out = call.output as Output;
    if (out.ok === false) continue;
    switch (call.name) {
      case 'check_stock': {
        if (typeof out.product === 'string') products.add(out.product);
        lines.push(why('stock_checked', out.product as string, out.variant as string, out.stock as number, out.inStock ? 1 : 0));
        break;
      }
      case 'get_delivery_fee':
        lines.push(out.status === 'found' ? why('delivery_fee', out.city as string, out.feeDh as number, out.deliveryHours as number) : why('delivery_unknown'));
        break;
      case 'compute_total':
        if (typeof out.totalDh === 'number') lines.push(why('total_computed', out.totalDh));
        if (typeof out.offer === 'string') lines.push(why('offer_applied', out.offer));
        for (const line of (out.lines as { name?: string }[] | undefined) ?? []) if (line.name) products.add(line.name);
        break;
      case 'send_media':
        lines.push(why(draft.state.media.find((m) => m.kind === 'video') && !draft.state.media.find((m) => m.kind === 'photo') ? 'video_sent' : 'photo_sent'));
        break;
      case 'upsert_order_draft': {
        const order = out.order as { number?: number } | undefined;
        const missing = (out.missing as string[] | undefined) ?? [];
        lines.push(why('order_updated', order?.number, missing.join(',')));
        if ((out.problems as string[] | undefined)?.some((p) => p.startsWith('invalid_phone'))) lines.push(why('phone_refused'));
        break;
      }
      case 'request_confirmation':
        lines.push(why('recap_server'));
        break;
      case 'confirm_order':
        lines.push(why('order_submitted', out.orderNumber as number));
        break;
      case 'escalate':
        lines.push(why('question_asked'));
        break;
      case 'handoff_to_human':
        lines.push(why('handed_to_seller'));
        break;
    }
  }
  if (draft.check.result !== 'blocked') for (const learned of draft.context.learnedAnswers) lines.push(why('learned_used', learned.question.slice(0, 120)));
  const ad = draft.context.ad;
  if (ad?.productName && products.has(ad.productName)) lines.push(why('ad_origin', ad.name));
  if (draft.check.result === 'retried') lines.push(why('reply_corrected'));
  if (draft.check.result !== 'blocked' && pricesIn(draft.text).length > 0) lines.push(why('amounts_verified'));
  if (draft.check.result === 'blocked') lines.push(why('reply_blocked', draft.check.failures.map((f) => f.detail).join(' ; ').slice(0, 280)));
  return [...new Set(lines)].slice(0, 20);
}
