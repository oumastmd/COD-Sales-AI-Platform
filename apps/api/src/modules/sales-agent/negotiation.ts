/**
 * How the shop haggles, decided by the server and never by the model. The seller sets the limit (`maxPercent`); the AI can only
 * ask for a concession and is told what it got.
 *
 * Like a merchant who knows his margin:
 *   - first push: no concession, the AI sells the value (quality, guarantee, pay on delivery, packs and offers);
 *   - then by steps (40 %, 70 %, 100 % of the limit), and never more than she asks for;
 *   - at the limit, a customer who still wants more is a question for the seller, with the numbers.
 */
export interface NegotiationInput {
  /** The most the AI may take off the goods on its own (percent); 0 = the price is firm. */
  maxPercent: number;
  /** Already granted in this conversation (percent). */
  currentPercent: number;
  /** How many times she already pushed before this one. */
  round: number;
  /** What she asks for, as a percent of the goods; null when she gave no number. */
  askedPercent: number | null;
}

export type NegotiationDecision =
  /** No room (limit 0): the price is firm. */
  | { kind: 'firm' }
  /** First push: no concession yet, the AI shows what the price is worth. */
  | { kind: 'resist' }
  /** A concession: the new total percent granted. `atLimit` when it is the most the AI may give. */
  | { kind: 'concede'; percent: number; atLimit: boolean }
  /** She asks for no more than she already has. */
  | { kind: 'hold'; percent: number }
  /** The AI went as far as it may and she wants more (or the price is firm and she insists): the seller decides. */
  | { kind: 'ask_seller' };

/** The share of the limit given at each push after the first one. */
const STEPS = [0.4, 0.7, 1];

const tenth = (value: number): number => Math.round(value * 10) / 10;

export function decideConcession({ maxPercent, currentPercent, round, askedPercent }: NegotiationInput): NegotiationDecision {
  if (askedPercent !== null && askedPercent <= currentPercent && currentPercent > 0) return { kind: 'hold', percent: currentPercent };
  if (maxPercent <= 0) return round >= 2 ? { kind: 'ask_seller' } : { kind: 'firm' };
  if (round === 0) return { kind: 'resist' };
  if (currentPercent >= maxPercent) return { kind: 'ask_seller' };
  const step = tenth(maxPercent * (STEPS[Math.min(round - 1, STEPS.length - 1)] ?? 1));
  const reachable = Math.max(currentPercent, Math.min(step, maxPercent));
  const percent = askedPercent === null ? reachable : Math.min(askedPercent, reachable);
  return { kind: 'concede', percent, atLimit: percent >= maxPercent };
}
