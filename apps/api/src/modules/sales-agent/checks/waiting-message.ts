import type { ConversationLanguage } from '../../../database/types.js';
import { latinLanguageOf, scriptOf } from '../../../text/language.js';

const WAITING: Record<ConversationLanguage, string> = {
  darija_arabic: 'لحظة من فضلك، غانتأكد وغنرجع ليك فأقرب وقت.',
  darija_latin: 'لحظة من فضلك، غانتأكد وغنرجع ليك فأقرب وقت.',
  french: 'Un instant, je vérifie et je reviens vers vous.',
  english: "One moment please, I'm checking and will get back to you.",
};

/** The language a fixed phrase is written in: her own words decide; the language the conversation was last known to be in is the fallback. */
export function fixedPhraseLanguage(customerTexts: string[], fallback: ConversationLanguage): ConversationLanguage {
  const text = customerTexts.join('\n');
  if (scriptOf(text) === 'arabic') return 'darija_arabic';
  const last = customerTexts.at(-1);
  const latin = (last ? latinLanguageOf(last) : null) ?? latinLanguageOf(text);
  // Darija is always answered in Arabic letters.
  if (latin === 'darija_latin') return 'darija_arabic';
  return latin ?? (fallback === 'darija_arabic' ? 'french' : fallback === 'darija_latin' ? 'darija_arabic' : fallback);
}

/**
 * The message a customer gets when the agent cannot answer (a reply the check refused twice): written in advance, in her
 * language and script, so nothing unchecked reaches her and no AI call is needed.
 */
export function waitingMessage(customerTexts: string[], fallback: ConversationLanguage): string {
  return WAITING[fixedPhraseLanguage(customerTexts, fallback)];
}

const RECAP_LEAD: Record<ConversationLanguage, string> = {
  darija_arabic: 'هاك الملخص ديال الطلب ديالك، شوفي من فضلك.',
  darija_latin: 'هاك الملخص ديال الطلب ديالك، شوفي من فضلك.',
  french: 'Voici le récapitulatif de votre commande.',
  english: 'Here is the summary of your order.',
};

const ORDER_THANKS: Record<ConversationLanguage, string> = {
  darija_arabic: 'شكرا بزاف! الطلب ديالك تسجل، والبوتيك غادي تتصل بيك باش تأكد التوصيل.',
  darija_latin: 'شكرا بزاف! الطلب ديالك تسجل، والبوتيك غادي تتصل بيك باش تأكد التوصيل.',
  french: 'Merci beaucoup ! Votre commande est enregistrée, la boutique vous contactera pour confirmer la livraison.',
  english: 'Thank you so much! Your order is registered, the shop will contact you to confirm the delivery.',
};

/**
 * Two moments where the model kept copying a French instruction into a darija answer (seen with the real model): the sentence
 * that introduces the order summary, and the thanks once the order is sent. Both are written in advance in her language and
 * script; the tool hands the model the sentence to use as it is.
 */
export function recapLeadPhrase(customerTexts: string[], fallback: ConversationLanguage): string {
  return RECAP_LEAD[fixedPhraseLanguage(customerTexts, fallback)];
}

export function orderThanksPhrase(customerTexts: string[], fallback: ConversationLanguage): string {
  return ORDER_THANKS[fixedPhraseLanguage(customerTexts, fallback)];
}

/** The question under the order summary, when the server queues the summary itself (the model forgot to ask for it). */
export const CONFIRM_QUESTION: Record<ConversationLanguage, string> = {
  darija_arabic: 'واش نأكد ليك الطلب؟',
  darija_latin: 'واش نأكد ليك الطلب؟',
  french: 'Je confirme votre commande ?',
  english: 'Shall I confirm your order?',
};
