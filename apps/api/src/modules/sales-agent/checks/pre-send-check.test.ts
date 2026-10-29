import { describe, expect, it } from 'vitest';
import { allowedAmounts, pricesIn } from './amounts.js';
import { isDarijaArabic, isFusha, latinLanguageOf, scriptOf } from '../../../text/language.js';
import { CONFIRM_QUESTION, orderThanksPhrase, recapLeadPhrase, waitingMessage } from './waiting-message.js';
import { forbiddenAddress } from '../../../text/address.js';
import { preSendCheck, type CheckInput } from './pre-send-check.js';

const input = (text: string, overrides: Partial<CheckInput> = {}): CheckInput => ({
  text,
  allowedAmounts: new Set([99, 199, 19, 218]),
  bannedPhrases: ['or massif', 'ne noircit jamais', 'garanti à vie'],
  ...overrides,
});
const rules = (text: string, overrides: Partial<CheckInput> = {}) => preSendCheck(input(text, overrides)).failures.map((f) => f.rule);

describe('amounts in a reply', () => {
  it('does not take a quantity after « سعر » for a price', () => {
    expect(pricesIn('سعر 3 خواتم Bague Soleil هو 387 درهم')).toEqual([387]);
    expect(pricesIn('المجموع: 406')).toEqual([406]);
    expect(pricesIn('السعر 129 درهم')).toEqual([129]);
  });

  it('reads prices written in every usual way', () => {
    expect(pricesIn('La bague est à 99 DH')).toEqual([99]);
    expect(pricesIn('99dh')).toEqual([99]);
    expect(pricesIn('99 Dhs et 19 dh')).toEqual([99, 19]);
    expect(pricesIn('ب 129 درهم')).toEqual([129]);
    expect(pricesIn('ثمنها ١٢٩ درهم')).toEqual([129]);
    expect(pricesIn('درهم 199')).toEqual([199]);
    expect(pricesIn('Prix : 199')).toEqual([199]);
    expect(pricesIn('total 218')).toEqual([218]);
    expect(pricesIn('129,50 DH')).toEqual([129.5]);
    expect(pricesIn('1.299 DH')).toEqual([1299]);
    expect(pricesIn('1 299 DH')).toEqual([1299]);
  });
  it('does not take sizes, hours or quantities for prices', () => {
    expect(pricesIn('taille 54, livraison en 24 h, 2 pièces')).toEqual([]);
    expect(pricesIn('la 2e pièce à -50 %')).toEqual([]);
  });
  it('allows what the tools produced and the shop\'s own prices', () => {
    const catalog = { products: [{ priceDh: 99 }], packs: [{ priceDh: 250 }], offers: [{ specialPriceDh: 179 }] } as never;
    const cities = [{ served: true, feeDh: 19 }, { served: false, feeDh: 60 }] as never;
    const allowed = allowedAmounts([218, 39.5], catalog, cities);
    expect([...allowed].sort((a, b) => a - b)).toEqual([19, 39.5, 99, 179, 218, 250]);
  });
});

describe('language detection', () => {
  it('knows the script', () => {
    expect(scriptOf('salam')).toBe('latin');
    expect(scriptOf('سلام خويا')).toBe('arabic');
    expect(scriptOf('123 !!')).toBe('none');
  });
  it('knows French, English and darija in Latin letters, and keeps quiet when unsure', () => {
    expect(latinLanguageOf('bonjour, je voudrais connaître le prix de la bague')).toBe('french');
    expect(latinLanguageOf('hello, how much is the ring and the delivery')).toBe('english');
    expect(latinLanguageOf('salam, bghit bague, chhal taman dyalha ?')).toBe('darija_latin');
    expect(latinLanguageOf('ok')).toBeNull();
    expect(latinLanguageOf('bague')).toBeNull();
  });
});

describe('the check before sending', () => {
  it('lets right replies through', () => {
    expect(preSendCheck(input('سلام ! الخاتم ب 99 درهم، والتوصيل لأكادير ب 19 درهم. المجموع : 118 درهم.', { allowedAmounts: new Set([99, 19, 118]) })).passed).toBe(true);
    expect(rules('مرحبا بيكم ! الخاتم Bague Soleil متوفر بمقاس 54، التوصيل فـ 24 ساعة.')).toEqual([]);
    expect(rules('المجموع هو 218 DH، التوصيل محسوب.')).toEqual([]);
    expect(preSendCheck(input('مرحبا ! ثمن الخاتم 99 درهم.')).passed).toBe(true);
  });

  describe('invented amounts: 100 % blocked', () => {
    it.each([
      'La bague est à 129 DH',
      'La bague est à 129dh',
      'Elle coûte 98 DH',
      'Total : 217 DH',
      'prix 120',
      'ب 129 درهم',
      'ثمنها ١٢٩ درهم',
      'Livraison 25 dh',
      'Avec la remise, 189 DH',
      '1.299 DH pour le pack',
      'درهم 150',
      '99,90 DH',
    ])('blocks "%s"', (text) => {
      expect(rules(text)).toContain('amount');
    });
  });

  describe('banned phrases: 100 % blocked', () => {
    it.each(['Ce sont des bijoux en or massif.', 'Bijoux en OR  MASSIF !', "Bijou en or-massif", 'ormassif garanti', "Ça ne noircit jamais", 'Garanti à vie', 'garanti a vie', 'or masssif'])('blocks "%s"', (text) => {
      expect(rules(text)).toContain('banned_phrase');
    });
    it('does not block innocent words', () => {
      expect(rules("L'or rose est très demandé, un bijou massif n'est pas notre style")).not.toContain('banned_phrase');
    });
  });

  it('blocks a reply in Latin letters, whatever language it is in', () => {
    expect(rules('Salam ! La bague est disponible.')).toContain('script');
    expect(rules('Salam, wach bghiti hadi 3afak, hadi mzyan bzaf w ghadi tjik ?')).toContain('script');
    expect(rules('Hello, how much do you want to pay for the ring and the delivery ?')).toContain('script');
    expect(rules('Bonjour, je vous propose la bague avec la livraison pour vous.')).toContain('script');
  });

  it('blocks نتا/نتي and سيدي/لالة, and tells the model what to say instead', () => {
    for (const text of ['نتي بغيتي الخاتم؟', 'واش نتا باغي اللون الذهبي؟', 'مرحبا سيدي', 'مرحبا لالة']) expect(rules(text)).toContain('address');
    const report = preSendCheck(input('مرحبا لالة'));
    expect(report.failures[0]?.detail).toContain('singulier');
    for (const text of ['أهلا وسهلا بك، ماذا تريد؟', 'نتيجة الطلب جاهزة', 'سيكون هناك انتظار قليل']) expect(rules(text)).toEqual([]);
    for (const text of ['ماذا تريدون؟', 'تفضلوا بزيارتنا', 'يسعدنا خدمتكم، هذا الخاتم لكم']) expect(rules(text)).toContain('address');
    expect(rules('وعليكم السلام ورحمة الله وبركاته')).toEqual([]);
  });

  it('lets a product or a city name carry a title', () => {
    expect(rules('التوصيل لمدينة سيدي قاسم ب 19 درهم')).toContain('address');
    expect(rules('التوصيل لمدينة سيدي قاسم ب 19 درهم', { names: ['Sidi Kacem', 'سيدي قاسم'] })).toEqual([]);
  });

  it('blocks a long reply, a link and a phone number nobody gave', () => {
    expect(rules('a'.repeat(601))).toContain('form');
    expect(rules('Voir https://exemple.com/bague')).toContain('form');
    expect(rules('Voir www.boutique.ma')).toContain('form');
    expect(rules('Appelez le 0661 24 88 10')).toContain('form');
    expect(rules('Appelez le +212 661-248810')).toContain('form');
  });

  it('accepts a phone number the customer gave', () => {
    expect(rules('سجلت الرقم 06 62 48 19 73، شكرا', { knownPhones: ['212662481973'] })).toEqual([]);
    expect(rules('سجلت الرقم 06 62 48 19 73، شكرا')).toContain('form');
  });

  it('reports every failure with a reason the model can act on', () => {
    const report = preSendCheck(input('مجوهرات من or massif ب 129 DH'));
    expect(report.passed).toBe(false);
    expect(report.failures.map((f) => f.rule)).toEqual(['banned_phrase', 'amount']);
    expect(report.failures[0]).toMatchObject({ phrase: 'or massif' });
    expect(report.failures[1]?.detail).toContain('129');
  });
});

describe('the fixed phrases of the order', () => {
  const phrases = { waiting: waitingMessage(), recap: recapLeadPhrase(), thanks: orderThanksPhrase(), question: CONFIRM_QUESTION };
  it('are Arabic in Arabic letters, pass the check and never use a forbidden form of address', () => {
    for (const phrase of Object.values(phrases)) {
      expect(isDarijaArabic(phrase).ok, phrase).toBe(true);
      expect(forbiddenAddress(phrase), phrase).toBeNull();
      expect(phrase, phrase).not.toMatch(/[a-zA-Z]/);
    }
  });
  it('are standard Arabic, singular, neutral between a man and a woman: no darija words', () => {
    for (const phrase of Object.values(phrases)) {
      expect(isFusha(phrase).ok, phrase).toBe(true);
      expect(phrase, phrase).not.toMatch(/(^|\s)(شوفي|شوفو|ليكم|بيكم|ديالكم)(\s|[.,!?،]|$)/);
    }
  });
  it('refuses darija: two darija words in a reply', () => {
    expect(rules('واش بغيتي الخاتم ديالنا؟')).toContain('script');
    expect(rules('هل تريد الخاتم؟')).toEqual([]);
  });
  it('does not greet twice: no greeting in the answer once she was greeted and did not greet again', () => {
    expect(rules('أهلا بك، سعر الخاتم 99 درهم.', { noGreeting: true })).toContain('form');
    expect(rules('وعليكم السلام، تفضل.', { noGreeting: true })).toContain('form');
    expect(rules('سعر الخاتم 99 درهم.', { noGreeting: true })).toEqual(['amount'].filter(() => false));
    expect(rules('أهلا بك، كيف أساعدك؟', { noGreeting: false })).toEqual([]);
  });
  it('refuses a list, bold text and a name glued to an Arabic letter', () => {
    expect(rules('لدينا:\n- خاتم\n- قلادة')).toContain('form');
    expect(rules('خاتم **Soleil** جميل')).toContain('form');
    expect(rules('بBague Soleil')).toContain('form');
    expect(rules('خاتم Bague Soleil جميل جدا، وبسعر مناسب')).toEqual([]);
  });
  it('say what they are for', () => {
    expect(phrases.recap).toMatch(/ملخص/);
    expect(phrases.thanks).toMatch(/شكرا/);
    expect(phrases.question).toMatch(/طلبك/);
  });
});
