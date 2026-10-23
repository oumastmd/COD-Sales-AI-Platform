import type { ConversationLanguage } from '../../../database/types.js';
import { latinLanguageOf, scriptOf } from '../../../text/language.js';

const WAITING: Record<ConversationLanguage, string> = {
  darija_arabic: 'لحظة من فضلك، غانتأكد وغنرجع ليك فأقرب وقت.',
  darija_latin: 'Chwiya afak, ghadi nt2ekked w nrje3 lik f aqrab wa9t.',
  french: 'Un instant, je vérifie et je reviens vers vous.',
  english: "One moment please, I'm checking and will get back to you.",
};

/**
 * The message a customer gets when the agent cannot answer (a reply the check refused twice): written in advance, in her
 * language and script, so nothing unchecked reaches her and no AI call is needed. Her own words decide; the language the
 * conversation was last known to be in is the fallback.
 */
export function waitingMessage(customerTexts: string[], fallback: ConversationLanguage): string {
  const text = customerTexts.join('\n');
  if (scriptOf(text) === 'arabic') return WAITING.darija_arabic;
  const latin = latinLanguageOf(text);
  const language = latin ?? (fallback === 'darija_arabic' ? 'french' : fallback);
  return WAITING[language];
}
