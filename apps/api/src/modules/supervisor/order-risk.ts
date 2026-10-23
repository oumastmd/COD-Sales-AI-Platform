export interface OrderFacts {
  number: number;
  totalDh: number;
  recipientName: string | null;
  recipientPhone: string | null;
  address: string | null;
  /** The delivery city is a row of the delivery table. */
  cityKnown: boolean;
  customer: {
    deliveredOrders: number;
    /** Returned or unreachable: the parcel did not end up paid. */
    refusedOrders: number;
  };
  /** Other open orders for the same phone number in the last 48 hours. */
  duplicates: { number: number }[];
  /** Other customers whose orders used this phone number in the last 30 days. */
  otherCustomersOnSamePhone: number;
  /** Average total of the shop's recent orders; null while there are too few to compare. */
  averageTotalDh: number | null;
  /** The AI judged the conversation tense; null when it was not asked. */
  tenseConversation: boolean | null;
}

export type RiskLevel = 'low' | 'medium' | 'high';

export interface RiskAssessment {
  score: number;
  level: RiskLevel;
  /** In French, for the seller: every signal that raised or lowered the score. */
  reasons: string[];
}

const LEVELS = { medium: 25, high: 60 } as const;

/** The score before the conversation is judged: tells whether judging it is worth a call. */
export function scoreOrder(facts: OrderFacts): RiskAssessment {
  let score = 0;
  const reasons: string[] = [];
  const add = (points: number, reason: string): void => {
    score += points;
    reasons.push(reason);
  };

  if (facts.duplicates.length > 0) add(50, `Commande semblable déjà ouverte pour ce numéro (${facts.duplicates.map((d) => `#${d.number}`).join(', ')})`);
  if (facts.customer.refusedOrders > 0) add(Math.min(70, 35 * facts.customer.refusedOrders), `${facts.customer.refusedOrders} commande(s) précédente(s) retournée(s) ou sans réponse`);
  if (facts.customer.deliveredOrders > 0) add(-15, `Cliente déjà livrée (${facts.customer.deliveredOrders} commande(s))`);
  if (facts.otherCustomersOnSamePhone > 0) add(20, 'Ce numéro est aussi utilisé par une autre cliente');
  if (facts.averageTotalDh !== null && facts.totalDh > facts.averageTotalDh * 2.5) add(20, `Montant inhabituel (${facts.totalDh} DH, la moyenne est ${Math.round(facts.averageTotalDh)} DH)`);
  if (!facts.address || facts.address.trim().length < 10) add(15, 'Adresse très courte');
  if (!facts.cityKnown) add(15, 'Ville hors du tableau de livraison');
  if (!facts.recipientName || facts.recipientName.trim().split(/\s+/).length < 2) add(10, 'Nom incomplet (un seul mot)');
  if (facts.recipientPhone && !/^\+212[67]/.test(facts.recipientPhone)) add(10, 'Numéro fixe (pas un mobile)');
  if (facts.tenseConversation) add(15, 'Conversation tendue');

  score = Math.max(0, Math.min(100, score));
  return { score, level: score >= LEVELS.high ? 'high' : score >= LEVELS.medium ? 'medium' : 'low', reasons };
}

/** Is it worth asking the AI whether the conversation is tense? Only when the rules leave a doubt. */
export const worthJudgingTone = (assessment: RiskAssessment): boolean => assessment.score >= 10 && assessment.level !== 'high';
