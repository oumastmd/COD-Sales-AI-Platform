import { describe, expect, it } from 'vitest';
import { isDarijaArabic, replyLanguageFor } from './language.js';
import { forbiddenAddress } from './address.js';

describe('replyLanguageFor', () => {
  it('is always simple standard Arabic in Arabic letters, whatever the customer writes', () => {
    expect(replyLanguageFor()).toContain('arabe standard');
    expect(replyLanguageFor()).toContain('lettres arabes');
  });
});

describe('isDarijaArabic', () => {
  it('refuses French, English and darija in Latin letters, to any customer', () => {
    expect(isDarijaArabic('La bague coûte 139 DH, et la livraison est de 19 DH pour vous.').ok).toBe(false);
    expect(isDarijaArabic('The ring costs 139 DH, delivery is 19 DH.').ok).toBe(false);
    expect(isDarijaArabic("Bghit n'3awd lik, la bague soleil katji 139 DH. Bghiti n'khdem lik commande ?").ok).toBe(false);
  });
  it('accepts Arabic letters with product names, amounts and DH in Latin letters', () => {
    expect(isDarijaArabic('البيگ سوليل كاتجي 139 درهم، بغيتو نديرو ليكم الطلب ؟').ok).toBe(true);
    expect(isDarijaArabic('مرحبا بيكم، الخاتم Bague Soleil ب 129 DH متوفر فأكادير والتوصيل مجاني.').ok).toBe(true);
    expect(isDarijaArabic('👍').ok).toBe(true);
  });
  it('does not count the names of the shop, nor DH', () => {
    expect(isDarijaArabic('سلام ! Bague Soleil ب 99 DH.').ok).toBe(false);
    expect(isDarijaArabic('سلام ! Bague Soleil ب 99 DH.', ['Bague Soleil']).ok).toBe(true);
    expect(isDarijaArabic('The ring Bague Soleil costs 99 DH.', ['Bague Soleil']).ok).toBe(false);
  });
});

describe('forbiddenAddress', () => {
  it.each(['نتي بغيتي؟', 'واش نتا بغيتي؟', 'انتا فين ساكن', 'إنتي مزيانة', 'نتايا', 'نتيا', 'ونتي', 'مرحبا سيدي', 'مرحبا لالة', 'شكرا لالا', 'مرحبا لَالَّة'])('finds a form of address in "%s"', (text) => {
    expect(forbiddenAddress(text)).not.toBeNull();
  });
  it.each(['نتيجة مزيانة', 'انتظار قليل', 'منتوج جديد', 'مرحبا بيكم، شنو بغيتو؟', 'عندكم ثلاثة ألوان', 'المنتي'])('lets "%s" through', (text) => {
    expect(forbiddenAddress(text)).toBeNull();
  });
  it('lets a product or a city name through', () => {
    expect(forbiddenAddress('التوصيل لمدينة سيدي قاسم ب 25 درهم')).not.toBeNull();
    expect(forbiddenAddress('التوصيل لمدينة سيدي قاسم ب 25 درهم', ['سيدي قاسم'])).toBeNull();
    expect(forbiddenAddress('خاتم لالة مريم متوفر', ['لالة مريم'])).toBeNull();
    expect(forbiddenAddress('مرحبا لالة، خاتم لالة مريم متوفر', ['لالة مريم'])).toBe('لاله');
  });
});
