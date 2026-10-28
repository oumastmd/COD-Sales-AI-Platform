/**
 * Messages written in advance: simple standard Arabic, written so that they suit a man or a woman (they leave without knowing
 * who reads them; owner's decision 28/10/2026). No language choice: the agent speaks one language. No AI call, nothing unchecked reaches her.
 */

/** What a customer gets when the agent cannot answer (a reply the check refused twice). */
export function waitingMessage(): string {
  return 'لحظة من فضلك، سأتأكد من ذلك وأعود إليك في أقرب وقت.';
}

/**
 * Two moments where the model kept copying a French instruction into an Arabic answer (seen with the real model): the sentence
 * that introduces the order summary, and the thanks once the order is sent. The tool hands the model the sentence to use as it is.
 */
export function recapLeadPhrase(): string {
  return 'إليك ملخص طلبك، يرجى مراجعته.';
}

export function orderThanksPhrase(): string {
  return 'شكرا جزيلا! تم تسجيل طلبك، وسيتصل بك المتجر لتأكيد التوصيل.';
}

/** The question under the order summary, when the server queues the summary itself (the model forgot to ask for it). */
export const CONFIRM_QUESTION = 'هل نؤكد طلبك؟';
