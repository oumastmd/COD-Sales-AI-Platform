import { describe, expect, it } from 'vitest';
import { noticeTemplateParams, noticeText } from './order-notices.js';

const order = { number: 1001, totalDh: 422, courierName: 'Colis Atlas' };

describe('the notices the shop sends when an order moves', () => {
  it('says the confirmation in her language and script', () => {
    expect(noticeText('confirmed', 'french', order)).toBe('Commande #1001 confirmée. Total : 422 DH. Le livreur vous appellera avant de passer. Merci !');
    expect(noticeText('confirmed', 'darija_latin', order)).toContain('#1001');
    expect(noticeText('confirmed', 'darija_latin', order)).toContain('422 درهم');
    expect(noticeText('confirmed', 'darija_arabic', order)).toMatch(/[؀-ۿ]/);
    expect(noticeText('confirmed', 'english', order)).toContain('confirmed');
  });

  it('names the courier when shipped, and works without one', () => {
    expect(noticeText('shipped', 'french', order)).toContain('avec Colis Atlas');
    expect(noticeText('shipped', 'darija_latin', order)).toContain('مع Colis Atlas');
    expect(noticeText('shipped', 'french', { ...order, courierName: null })).toBe('Votre commande #1001 est expédiée. Le livreur vous appellera avant de passer.');
  });

  it('fills the template the same way', () => {
    expect(noticeTemplateParams('confirmed', order)).toEqual(['1001', '422']);
    expect(noticeTemplateParams('shipped', order)).toEqual(['1001', 'Colis Atlas']);
    expect(noticeTemplateParams('shipped', { ...order, courierName: null })).toEqual(['1001', 'notre livreur']);
  });
});
