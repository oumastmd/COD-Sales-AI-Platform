/**
 * Messages written in advance: darija in Arabic letters, in the polite plural (they leave without knowing the customer's gender,
 * owner's decision 27/10/2026). No language choice: the agent speaks one language. No AI call, nothing unchecked reaches her.
 */

/** What a customer gets when the agent cannot answer (a reply the check refused twice). */
export function waitingMessage(): string {
  return 'لحظة من فضلكم، غادي نتأكد ونرجع ليكم فأقرب وقت.';
}

/**
 * Two moments where the model kept copying a French instruction into a darija answer (seen with the real model): the sentence
 * that introduces the order summary, and the thanks once the order is sent. The tool hands the model the sentence to use as it is.
 */
export function recapLeadPhrase(): string {
  return 'هاك الملخص ديال الطلب، شوفو من فضلكم.';
}

export function orderThanksPhrase(): string {
  return 'شكرا بزاف! الطلب ديالكم تسجل، والبوتيك غادي تتصل بيكم باش تأكد التوصيل.';
}

/** The question under the order summary, when the server queues the summary itself (the model forgot to ask for it). */
export const CONFIRM_QUESTION = 'واش نأكدو الطلب؟';
