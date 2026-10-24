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

/**
 * Does the reply speak the customer's language, in her script? Arabic letters answered in Latin letters (or the reverse) is
 * always a failure; between Latin languages only when both sides are clear.
 */
export function sameLanguage(customerTexts: string[], reply: string): LanguageVerdict {
  // Her last message decides: she may switch language or script in the middle of the conversation (validation 24/10/2026: a
  // question in Arabic letters, after four in Latin letters, was answered in Latin letters and the check let it through).
  const last = customerTexts.at(-1) ?? '';
  const all = customerTexts.join('\n');
  const customerScript = scriptOf(last) === 'none' ? scriptOf(all) : scriptOf(last);
  const replyScript = scriptOf(reply);
  if (customerScript === 'none' || replyScript === 'none') return { ok: true };
  // Darija is always answered in Arabic letters, whatever the script she writes it in (owner's decision 25/10/2026: darija in Latin
  // letters gives unclear sentences). So a darija written in Latin letters wants an Arabic-letter reply.
  const wanted = customerScript === 'latin' ? (latinLanguageOf(last) ?? latinLanguageOf(all)) : null;
  if (wanted === 'darija_latin') {
    if (replyScript === 'arabic') return { ok: true };
    const got = latinLanguageOf(reply);
    if (got === 'darija_latin') return { ok: false, detail: 'la darija doit être écrite en lettres arabes, la réponse est en lettres latines' };
    if (got) return { ok: false, detail: `la cliente écrit en darija, la réponse est en ${got}` };
    return { ok: true };
  }
  // Latin letters that tell no language (« bghit bague soleil »): an Arabic-letter reply is the darija policy, not an error.
  if (customerScript === 'latin' && wanted === null && replyScript === 'arabic') return { ok: true };
  if (customerScript !== replyScript) return { ok: false, detail: `la cliente écrit en lettres ${customerScript === 'arabic' ? 'arabes' : 'latines'}, la réponse est en lettres ${replyScript === 'arabic' ? 'arabes' : 'latines'}` };
  if (customerScript === 'latin' && wanted) {
    const got = latinLanguageOf(reply);
    if (got && wanted !== got) return { ok: false, detail: `la cliente écrit en ${wanted.replace('_', ' ')}, la réponse est en ${got.replace('_', ' ')}` };
  }
  return { ok: true };
}

const LANGUAGE_NAMES: Record<'darija_arabic' | LatinLanguage, string> = {
  darija_latin: 'en darija marocaine écrite en lettres ARABES (même si elle écrit en lettres latines)',
  darija_arabic: 'en darija écrite en lettres arabes',
  french: 'en français',
  english: 'en anglais',
};

/**
 * The language the reply must be in, said plainly for the model (« en darija marocaine écrite en lettres latines »): her last
 * message first, since she may switch; null when her words do not tell.
 */
export function replyLanguageFor(customerTexts: string[]): string | null {
  const last = customerTexts.at(-1);
  const language = (last ? conversationLanguageOf([last]) : null) ?? conversationLanguageOf(customerTexts);
  return language ? LANGUAGE_NAMES[language] : null;
}

/** The language to remember for the conversation (`conversations.language`), or null when the customer's words do not tell. */
export function conversationLanguageOf(customerTexts: string[]): 'darija_arabic' | LatinLanguage | null {
  const text = customerTexts.join('\n');
  const script = scriptOf(text);
  if (script === 'arabic') return 'darija_arabic';
  return script === 'latin' ? latinLanguageOf(text) : null;
}
