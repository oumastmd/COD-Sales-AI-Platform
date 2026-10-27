import { describe, expect, it } from 'vitest';
import { NOTICE_TEMPLATES, noticeTemplateParams, noticeText } from './order-notices.js';

const order = { number: 1001, totalDh: 422, courierName: 'Colis Atlas' };

describe('the notices the shop sends when an order moves', () => {
  it('says the confirmation in darija, Arabic letters, polite plural', () => {
    const text = noticeText('confirmed', order);
    expect(text).toBe('الطلب ديالكم #1001 تأكد. المجموع: 422 درهم. الموزع غادي يتصل بيكم قبل ما يدوز. شكرا !');
    expect(text).not.toMatch(/[a-zA-Z]/);
  });

  it('names the courier when shipped, and works without one', () => {
    expect(noticeText('shipped', order)).toContain('مع Colis Atlas');
    expect(noticeText('shipped', { ...order, courierName: null })).toBe('الطلب ديالكم #1001 تصيفط. الموزع غادي يتصل بيكم قبل ما يدوز.');
  });

  it('uses the Arabic Meta templates', () => {
    expect(NOTICE_TEMPLATES).toEqual({ confirmed: { name: 'order_confirmation_ar', language: 'ar' }, shipped: { name: 'order_shipped_ar', language: 'ar' } });
  });

  it('fills the template the same way', () => {
    expect(noticeTemplateParams('confirmed', order)).toEqual(['1001', '422']);
    expect(noticeTemplateParams('shipped', order)).toEqual(['1001', 'Colis Atlas']);
    expect(noticeTemplateParams('shipped', { ...order, courierName: null })).toEqual(['1001', 'شركة التوصيل']);
  });
});
