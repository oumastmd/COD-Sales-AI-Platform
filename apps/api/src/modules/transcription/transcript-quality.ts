import { editDistance, normalizeText } from '../../text/normalize.js';

export interface TranscriptAssessment {
  uncertain: boolean;
  reason?: 'empty' | 'too_short' | 'sparse' | 'repetitive' | 'known_noise';
}

/** What the transcription model invents on silence or music (it was trained on subtitles). */
const KNOWN_NOISE = [
  'thank you for watching',
  'thanks for watching',
  "merci d'avoir regardé",
  'merci davoir regarde',
  'sous-titres',
  'sous titres',
  'amara.org',
  'please subscribe',
  'subscribe to',
  'ترجمة نانسي',
  'اشتركوا في القناة',
  'اشترك في القناة',
];

/**
 * Is this transcript to be trusted? The agent never guesses on a doubtful voice note: it asks the customer to repeat or to
 * write. Doubtful means: nothing (or almost) was heard, far too few words for the length of the audio, the same word over
 * and over, or a phrase the model makes up on silence.
 */
/**
 * Do two transcripts of the same voice note say the same thing? The hinted pass may fix a word (« التهب » → « الذهب »), but on
 * a near-silent note it writes a whole customer message out of the hint itself: then it is not the same thing at all.
 */
export function sameTranscript(plain: string, hinted: string, minSimilarity = 0.6): boolean {
  const a = normalizeText(plain);
  const b = normalizeText(hinted);
  const longest = Math.max(a.length, b.length);
  if (longest === 0) return true;
  return 1 - editDistance(a, b) / longest >= minSimilarity;
}

export function assessTranscript(text: string, durationSeconds: number | undefined): TranscriptAssessment {
  const trimmed = text.trim();
  const letters = (trimmed.match(/\p{L}/gu) ?? []).length;
  if (letters === 0) return { uncertain: true, reason: 'empty' };
  const lower = trimmed.toLowerCase();
  if (KNOWN_NOISE.some((noise) => lower.includes(noise))) return { uncertain: true, reason: 'known_noise' };
  if (letters < 3) return { uncertain: true, reason: 'too_short' };
  if (durationSeconds !== undefined && durationSeconds >= 5 && letters / durationSeconds < 1.5) return { uncertain: true, reason: 'sparse' };
  const words = lower.split(/\s+/).filter(Boolean);
  const counts = new Map<string, number>();
  for (const word of words) counts.set(word, (counts.get(word) ?? 0) + 1);
  const most = Math.max(...counts.values());
  if (words.length >= 4 && most / words.length > 0.6) return { uncertain: true, reason: 'repetitive' };
  return { uncertain: false };
}
