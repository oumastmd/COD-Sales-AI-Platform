import { normalizeText } from './normalize.js';

export type Script = 'arabic' | 'latin' | 'none';
export type LatinLanguage = 'french' | 'english' | 'darija_latin';

export function scriptOf(text: string): Script {
  const arabic = (text.match(/[\u0600-\u06FF]/g) ?? []).length;
  const latin = (text.match(/[a-zA-ZÀ-ÿ]/g) ?? []).length;
  if (arabic + latin === 0) return 'none';
  return arabic >= latin ? 'arabic' : 'latin';
}

const words = (list: string): Set<string> => new Set(list.split(/\s+/).filter(Boolean));

// Product and shop nouns (bague, commande, prix, livraison, ville…) are left out of every list: Moroccan customers and shops write
// them in French inside darija sentences, so they say nothing about the language of the sentence.
const FRENCH = words(
  'je tu il elle nous vous ils bonjour bonsoir merci est sont pas des les une un avec pour voudrais voudrai combien svp oui non quel quelle quels votre vos ma mon mes le la de du ce cet cette ces suis ai avez avoir être comment pourquoi quand où dans sur sans très aussi mais ou et donc pouvez peut puis voila voilà salut',
);
const ENGLISH = words(
  'the is are you your how much price hello hi hey thanks thank please delivery ring necklace do does what can could would like want need have has i my me we with for and not yes no ok order address city size color available stock where when why which this that it of to in on at',
);
const DARIJA_LATIN = words(
  'salam slm salamu bghit bghina bghiti wach wash kayn kayna kayen chhal shhal chal b9addach bch7al bsh7al bshhal dyal dial diali dyali mzyan mzyana afak 3afak safi iyeh iyah wah ghadi fin fine kifach kifash ana nta nti hadi hada had mn f l ou w bzaf shukran choukran mrhba merhba lhamdulillah inchallah machi mashi daba bla ghir ila ma3endi 3andi 3andek andek 3ndk wakha wkha nn lla la3 zwin zwina n9der t9der nconfirmi nconfirmiw sift 3tini 3titi khassni khasni hna temma tema chno shno cho ach aji jibi lik lek katji kayji kat ka khdem n3awd 3awd nkhdem katkhdem kaykhdem',
);

const tokens = (text: string): string[] => normalizeText(text).split(' ').filter(Boolean);

function score(list: Set<string>, all: string[]): number {
  return all.filter((token) => list.has(token)).length;
}

/**
 * The language of Latin-script text, or null when it cannot tell (too few telling words, or a tie). It only needs to be right
 * when it speaks: the check compares two confident answers and stays silent otherwise.
 */
export function latinLanguageOf(text: string): LatinLanguage | null {
  const all = tokens(text);
  const scores: [LatinLanguage, number][] = [
    ['french', score(FRENCH, all)],
    ['english', score(ENGLISH, all)],
    ['darija_latin', score(DARIJA_LATIN, all)],
  ];
  scores.sort((a, b) => b[1] - a[1]);
  const [best, second] = scores;
  if (!best || !second || best[1] < 2 || best[1] === second[1]) return null;
  return best[0];
}

export interface LanguageVerdict {
  ok: boolean;
  detail?: string;
}

/** The one language every reply is written in (owner, 28/10/2026): simple, polite standard Arabic, whatever the customer writes. */
export const REPLY_LANGUAGE = 'en arabe standard (fus\'ha) simple et poli, en lettres arabes (jamais en darija, en français, en anglais ni en lettres latines)';

export function replyLanguageFor(): string {
  return REPLY_LANGUAGE;
}

/**
 * Is the reply written in Arabic letters? A reply mostly in Latin letters is refused, whatever the customer wrote. The names the
 * shop gave in Latin letters (`names`: products, cities), « DH » and the like do not count: « سلام ! الخاتم Bague Soleil ب 99 DH »
 * is darija; the Arabic must dominate what is left (`scriptOf`).
 */
export function isDarijaArabic(reply: string, names: string[] = []): LanguageVerdict {
  let padded = ` ${normalizeText(reply)} `;
  for (const name of [...names].sort((a, b) => b.length - a.length)) {
    const normalized = normalizeText(name);
    if (normalized) padded = padded.split(` ${normalized} `).join(' ');
  }
  padded = padded.replace(/ (dh|dhs|mad|dirhams?) /g, ' ');
  if (scriptOf(padded) !== 'latin') return { ok: true };
  return { ok: false, detail: 'la réponse doit être en arabe standard simple, en lettres arabes ; elle est en lettres latines (ni français, ni anglais)' };
}

/** Darija words that standard Arabic does not use: two of them in a reply mean it is darija, not fus'ha (owner, 28/10/2026). */
const DARIJA_WORDS = new Set(
  'ديال ديالك ديالكم ديالي ديالها ديالو ديالنا واش شنو شحال بشحال كاين كاينة كاينين غادي غادية بزاف دابا بغيت بغيتي بغيتو باغي باش هاد هادي هادا فين كيفاش مزيان مزيانة صافي واخا ماشي حيت علاش كنعرفو كنتمناو عندنا_دابا راه نديرو ندير تقدري تقدر نعاونك نعاونكم شوف شوفي شوفو بيكم ليكم ليك بيك'
    .split(' ')
    .filter((w) => !w.includes('_'))
    .map(normalizeText),
);

/** Is the reply standard Arabic, not darija? Arabic letters are checked by `isDarijaArabic`; this counts darija words. */
export function isFusha(reply: string): LanguageVerdict {
  const found = normalizeText(reply).split(' ').filter((t) => DARIJA_WORDS.has(t));
  if (new Set(found).size < 2) return { ok: true };
  return { ok: false, detail: `la réponse est en darija (« ${[...new Set(found)].slice(0, 3).join(' », « ')} ») : écris en arabe standard simple` };
}

/** The language to remember for the conversation (`conversations.language`), or null when the customer's words do not tell. */
export function conversationLanguageOf(customerTexts: string[]): 'darija_arabic' | LatinLanguage | null {
  const text = customerTexts.join('\n');
  const script = scriptOf(text);
  if (script === 'arabic') return 'darija_arabic';
  return script === 'latin' ? latinLanguageOf(text) : null;
}
