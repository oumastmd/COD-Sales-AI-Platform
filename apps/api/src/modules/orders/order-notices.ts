/** What the shop writes to a customer by itself when her order moves. */
export type NoticeKind = 'confirmed' | 'shipped';

export interface NoticeOrder {
  number: number;
  totalDh: number;
  courierName: string | null;
}

/** The approved WhatsApp templates (Meta) for the same notices: they are the only way to write after the 24-hour window. */
export const NOTICE_TEMPLATES: Record<NoticeKind, { name: string; language: string }> = {
  confirmed: { name: 'order_confirmation_ar', language: 'ar' },
  shipped: { name: 'order_shipped_ar', language: 'ar' },
};

/** The values filled into the body of the template, in order ({{1}}, {{2}}…). */
export function noticeTemplateParams(kind: NoticeKind, order: NoticeOrder): string[] {
  return kind === 'confirmed' ? [String(order.number), String(order.totalDh)] : [String(order.number), order.courierName ?? 'شركة التوصيل'];
}

/**
 * The notice in darija, Arabic letters, polite plural (written in advance: no AI call, nothing unchecked reaches her). Inside the
 * 24-hour window this is the message itself; outside, it is what the seller reads while Meta sends the template.
 */
export function noticeText(kind: NoticeKind, order: NoticeOrder): string {
  const n = order.number;
  if (kind === 'confirmed') return `الطلب ديالكم #${n} تأكد. المجموع: ${order.totalDh} درهم. الموزع غادي يتصل بيكم قبل ما يدوز. شكرا !`;
  const courier = order.courierName ? ` مع ${order.courierName}` : '';
  return `الطلب ديالكم #${n} تصيفط${courier}. الموزع غادي يتصل بيكم قبل ما يدوز.`;
}
