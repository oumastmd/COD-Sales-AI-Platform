import { normalizeText } from './normalize.js';

/** Darija « you » pronouns the agent never uses (owner, 27/10/2026). */
const PRONOUNS = new Set(['نتا', 'نتي', 'انتا', 'انتي', 'نتايا', 'نتيا'].map(normalizeText));
/**
 * Plural « you » in standard Arabic (owner, 28/10/2026: one person, in the singular). Whole words: « عليكم » stays allowed, it is
 * the answer to the greeting (« وعليكم السلام »).
 */
const PLURAL = new Set(['تريدون', 'ترغبون', 'تحتاجون', 'تفضلوا', 'بكم', 'لكم', 'إليكم', 'اليكم', 'لديكم', 'يمكنكم', 'طلبكم', 'مساعدتكم', 'أنتم', 'انتم'].map(normalizeText));
/** Titles the agent never uses as a form of address. « لالة » and « لالا » are normalized the way `normalizeText` writes them. */
const TITLES = new Set(['سيدي', 'لالة', 'لالا'].map(normalizeText));

/**
 * The forbidden form of address in a reply (« نتي », « سيدي »…), as a whole word, or null. Whole words only: « نتيجة » and
 * « انتظار » pass. `names` are words that may contain one legitimately (a product « لالة مريم », a city « سيدي قاسم »): they are
 * taken out before the search.
 */
export function forbiddenAddress(text: string, names: string[] = []): string | null {
  let padded = ` ${normalizeText(text)} `;
  for (const name of names) {
    const normalized = normalizeText(name);
    if (normalized) padded = padded.split(` ${normalized} `).join(' ');
  }
  for (const token of padded.split(' ').filter(Boolean)) {
    if (TITLES.has(token) || PRONOUNS.has(token) || PLURAL.has(token)) return token;
    // « وبكم », « ولكم »: with « و » stuck to it.
    if (/^و/.test(token) && PLURAL.has(token.slice(1))) return token;
    // « ونتي », « فنتا »: the pronoun with « و » or « ف » stuck to it.
    if (/^[وف]/.test(token) && PRONOUNS.has(token.slice(1))) return token;
  }
  return null;
}
