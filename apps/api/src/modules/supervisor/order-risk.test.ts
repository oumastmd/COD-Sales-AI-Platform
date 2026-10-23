import { describe, expect, it } from 'vitest';
import { scoreOrder, worthJudgingTone, type OrderFacts } from './order-risk.js';

const facts = (overrides: Partial<OrderFacts> = {}): OrderFacts => ({
  number: 1050,
  totalDh: 129,
  recipientName: 'Khadija Elalami',
  recipientPhone: '+212662481973',
  address: 'Hay Salam, bloc C, n° 14',
  cityKnown: true,
  customer: { deliveredOrders: 0, refusedOrders: 0 },
  duplicates: [],
  otherCustomersOnSamePhone: 0,
  averageTotalDh: 150,
  tenseConversation: null,
  ...overrides,
});

describe('the risk of an order', () => {
  it('is low for a plain order', () => {
    expect(scoreOrder(facts())).toEqual({ score: 0, level: 'low', reasons: [] });
  });
  it('is lower for a customer who was already delivered', () => {
    const result = scoreOrder(facts({ customer: { deliveredOrders: 2, refusedOrders: 0 }, address: 'a' }));
    expect(result.score).toBe(0);
    expect(result.reasons.join()).toContain('déjà livrée');
  });
  it('is medium after one refused parcel', () => {
    expect(scoreOrder(facts({ customer: { deliveredOrders: 0, refusedOrders: 1 } }))).toMatchObject({ score: 35, level: 'medium' });
  });
  it('is high for a duplicate with a short address', () => {
    const result = scoreOrder(facts({ duplicates: [{ number: 1043 }], address: 'Agadir' }));
    expect(result).toMatchObject({ score: 65, level: 'high' });
    expect(result.reasons[0]).toContain('#1043');
  });
  it('flags an unusual amount only against enough history', () => {
    expect(scoreOrder(facts({ totalDh: 500 })).reasons.join()).toContain('Montant inhabituel');
    expect(scoreOrder(facts({ totalDh: 500, averageTotalDh: null })).reasons).toEqual([]);
  });
  it('adds up small signals', () => {
    const result = scoreOrder(facts({ recipientName: 'Khadija', recipientPhone: '+212528223344', cityKnown: false }));
    expect(result.reasons).toEqual(['Ville hors du tableau de livraison', 'Nom incomplet (un seul mot)', 'Numéro fixe (pas un mobile)']);
    expect(result).toMatchObject({ score: 35, level: 'medium' });
  });
  it('judges the tone only when the rules leave a doubt', () => {
    expect(worthJudgingTone(scoreOrder(facts()))).toBe(false);
    expect(worthJudgingTone(scoreOrder(facts({ address: 'Agadir' })))).toBe(true);
    expect(worthJudgingTone(scoreOrder(facts({ duplicates: [{ number: 1 }], address: 'x' })))).toBe(false);
  });
  it('counts a tense conversation', () => {
    expect(scoreOrder(facts({ address: 'Agadir', tenseConversation: true }))).toMatchObject({ score: 30, level: 'medium' });
  });
});
