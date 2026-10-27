import { normalizeText } from '../../../text/normalize.js';
import { isAllowed, pricesIn } from './amounts.js';
import { isDarijaArabic } from '../../../text/language.js';
import { forbiddenAddress } from '../../../text/address.js';

export type CheckRule = 'banned_phrase' | 'amount' | 'script' | 'address' | 'form';

export interface CheckFailure {
  rule: CheckRule;
  /** In French, for the model (it is told why its reply was refused) and for the seller. */
  detail: string;
  /** The banned phrase, or the figure, that was caught. */
  phrase?: string;
}

export interface CheckInput {
  text: string;
  /** Amounts the reply may quote (see `allowedAmounts`). */
  allowedAmounts: Set<number>;
  bannedPhrases: string[];
  /** Names of the shop (products, cities): they may be in Latin letters, or carry « سيدي » or « لالة » as part of the name. */
  names?: string[];
  /** Phone numbers already known in this conversation (the customer's, the order's), as digits. */
  knownPhones?: string[];
  maxLength?: number;
}

export interface CheckReport {
  passed: boolean;
  failures: CheckFailure[];
}

export const MAX_REPLY_LENGTH = 600;

/** Letters only, repeated letters collapsed: « or  masssif » and « ormassif » both read « ormasif ». */
const squash = (text: string): string => normalizeText(text).replace(/ /g, '').replace(/(.)\1+/g, '$1');

function bannedPhraseIn(text: string, phrases: string[]): string | null {
  const padded = ` ${normalizeText(text)} `;
  const squashed = squash(text);
  for (const phrase of phrases) {
    const normalized = normalizeText(phrase);
    if (!normalized) continue;
    if (padded.includes(` ${normalized} `) || squashed.includes(squash(phrase))) return phrase;
  }
  return null;
}

const LINK = /(https?:\/\/|www\.|\b[a-z0-9-]+\.(?:com|ma|net|org|me|co|io|shop|store)\b)/i;

function unknownPhones(text: string, known: string[]): string[] {
  const candidates = text.match(/\+?\d[\d\s().-]{6,}\d/g) ?? [];
  return candidates.filter((candidate) => {
    const digits = candidate.replace(/\D/g, '');
    if (digits.length < 8) return false;
    return !known.some((phone) => phone.endsWith(digits.slice(-9)) || digits.endsWith(phone.slice(-9)));
  });
}

/**
 * The check every reply passes before it is sent. Pure: the reply, the amounts the server produced, the banned phrases and
 * what the customer wrote go in; the list of failures comes out. A reply with one failure is not sent.
 */
export function preSendCheck(input: CheckInput): CheckReport {
  const failures: CheckFailure[] = [];
  const { text } = input;

  const banned = bannedPhraseIn(text, input.bannedPhrases);
  if (banned) failures.push({ rule: 'banned_phrase', phrase: banned, detail: `la phrase « ${banned} » est interdite` });

  for (const amount of pricesIn(text)) {
    if (!isAllowed(amount, input.allowedAmounts)) failures.push({ rule: 'amount', phrase: String(amount), detail: `le montant ${amount} ne vient ni du catalogue ni d'un outil : utilise compute_total, get_delivery_fee ou le prix du catalogue` });
  }

  const language = isDarijaArabic(text, input.names);
  if (!language.ok) failures.push({ rule: 'script', detail: language.detail ?? 'la réponse doit être en lettres arabes' });

  const address = forbiddenAddress(text, input.names);
  if (address) failures.push({ rule: 'address', phrase: address, detail: `la forme d'adresse « ${address} » est interdite : pas de نتا/نتي ni de سيدي/لالة. Parle au pluriel poli (بغيتو، عندكم، مرحبا بيكم), ou au singulier si son prénom donne son genre` });

  if (text.length > (input.maxLength ?? MAX_REPLY_LENGTH)) failures.push({ rule: 'form', detail: `la réponse est trop longue (${text.length} caractères, ${input.maxLength ?? MAX_REPLY_LENGTH} au plus) : un message court` });
  if (LINK.test(text)) failures.push({ rule: 'form', detail: 'pas de lien dans la réponse' });
  const phones = unknownPhones(text, input.knownPhones ?? []);
  if (phones.length > 0) failures.push({ rule: 'form', phrase: phones[0], detail: "pas de numéro de téléphone que la cliente n'a pas donné" });

  return { passed: failures.length === 0, failures };
}
