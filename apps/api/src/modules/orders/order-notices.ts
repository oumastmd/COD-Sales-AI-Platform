import type { ConversationLanguage } from '../../database/types.js';

/** What the shop writes to a customer by itself when her order moves. */
export type NoticeKind = 'confirmed' | 'shipped';

export interface NoticeOrder {
  number: number;
  totalDh: number;
  courierName: string | null;
}

/** The approved WhatsApp templates (Meta) for the same notices: they are the only way to write after the 24-hour window. */
export const NOTICE_TEMPLATES: Record<NoticeKind, { name: string; language: string }> = {
  confirmed: { name: 'order_confirmation', language: 'fr' },
  shipped: { name: 'order_shipped', language: 'fr' },
};

/** The values filled into the body of the template, in order ({{1}}, {{2}}…). */
export function noticeTemplateParams(kind: NoticeKind, order: NoticeOrder): string[] {
  return kind === 'confirmed' ? [String(order.number), String(order.totalDh)] : [String(order.number), order.courierName ?? 'notre livreur'];
}

const WITH = { french: 'avec', english: 'with', darija_latin: 'm3a', darija_arabic: 'مع' } as const;

/**
 * The notice in her language and script (written in advance: no AI call, nothing unchecked reaches her). Inside the 24-hour
 * window this is the message itself; outside, it is what the seller reads while Meta sends the template.
 */
export function noticeText(kind: NoticeKind, language: ConversationLanguage, order: NoticeOrder): string {
  const n = order.number;
  const courier = order.courierName ? ` ${WITH[language]} ${order.courierName}` : '';
  if (kind === 'confirmed') {
    switch (language) {
      case 'darija_arabic':
        return `الطلب ديالك #${n} تأكد. المجموع: ${order.totalDh} درهم. الموزع غادي يتصل بيك قبل ما يدوز. شكرا !`;
      case 'darija_latin':
        return `Tlabek #${n} t2ekked. L'total: ${order.totalDh} DH. L'livreur ghadi ytsel bik qbel ma ydouz. Choukran !`;
      case 'english':
        return `Order #${n} confirmed. Total: ${order.totalDh} DH. The courier will call you before delivery. Thank you!`;
      default:
        return `Commande #${n} confirmée. Total : ${order.totalDh} DH. Le livreur vous appellera avant de passer. Merci !`;
    }
  }
  switch (language) {
    case 'darija_arabic':
      return `الطلب ديالك #${n} تصيفط${courier}. الموزع غادي يتصل بيك قبل ما يدوز.`;
    case 'darija_latin':
      return `Tlabek #${n} tsifet${courier}. L'livreur ghadi ytsel bik qbel ma ydouz.`;
    case 'english':
      return `Your order #${n} has been shipped${courier}. The courier will call you before delivery.`;
    default:
      return `Votre commande #${n} est expédiée${courier}. Le livreur vous appellera avant de passer.`;
  }
}
