import { describe, expect, it } from 'vitest';
import { allowedAmounts, pricesIn } from './amounts.js';
import { latinLanguageOf, sameLanguage, scriptOf } from '../../../text/language.js';
import { fixedPhraseLanguage, orderThanksPhrase, recapLeadPhrase } from './waiting-message.js';
import { preSendCheck, type CheckInput } from './pre-send-check.js';

const input = (text: string, overrides: Partial<CheckInput> = {}): CheckInput => ({
  text,
  allowedAmounts: new Set([99, 199, 19, 218]),
  bannedPhrases: ['or massif', 'ne noircit jamais', 'garanti à vie'],
  customerTexts: ['salam bghit bague'],
  ...overrides,
});
const rules = (text: string, overrides: Partial<CheckInput> = {}) => preSendCheck(input(text, overrides)).failures.map((f) => f.rule);

describe('amounts in a reply', () => {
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
    expect(rules('Salam ! La bague est disponible en taille 54, livraison en 24 h.', { customerTexts: ['salam'] })).toEqual([]);
    expect(rules('Le total est de 218 DH, livraison comprise.', { customerTexts: ['bonjour, je voudrais la parure svp'] })).toEqual([]);
    expect(preSendCheck(input('مرحبا ! ثمن الخاتم 99 درهم.', { customerTexts: ['سلام بغيت خاتم'] })).passed).toBe(true);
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
      expect(rules(text, { customerTexts: ['bonjour je voudrais la bague svp'] })).toContain('amount');
    });
  });

  describe('banned phrases: 100 % blocked', () => {
    it.each(['Ce sont des bijoux en or massif.', 'Bijoux en OR  MASSIF !', "Bijou en or-massif", 'ormassif garanti', "Ça ne noircit jamais", 'Garanti à vie', 'garanti a vie', 'or masssif'])('blocks "%s"', (text) => {
      expect(rules(text, { customerTexts: ['bonjour, je voudrais la bague svp'] })).toContain('banned_phrase');
    });
    it('does not block innocent words', () => {
      expect(rules("L'or rose est très demandé, un bijou massif n'est pas notre style", { customerTexts: ['bonjour, je voudrais la bague svp'] })).toEqual([]);
    });
  });

  it('blocks a reply in the wrong script', () => {
    expect(rules('Salam ! La bague est disponible.', { customerTexts: ['سلام بغيت خاتم'] })).toContain('script');
    expect(rules('Salam, wach bghiti hadi 3afak, hadi mzyan bzaf w ghadi tjik ?', { customerTexts: ['salam bghit bague'] })).toContain('script');
  });

  it('blocks a reply in the wrong language when both are clear', () => {
    expect(rules('Hello, how much do you want to pay for the ring and the delivery ?', { customerTexts: ['bonjour, je voudrais connaître le prix de la bague'] })).toContain('language');
    expect(rules('Bonjour, je vous propose la bague avec la livraison pour vous.', { customerTexts: ['salam, bghit bague, chhal taman dyalha ?'] })).toContain('language');
  });

  it('blocks a long reply, a link and a phone number nobody gave', () => {
    expect(rules('a'.repeat(601), { customerTexts: ['a'] })).toContain('form');
    expect(rules('Voir https://exemple.com/bague')).toContain('form');
    expect(rules('Voir www.boutique.ma')).toContain('form');
    expect(rules('Appelez le 0661 24 88 10')).toContain('form');
    expect(rules('Appelez le +212 661-248810')).toContain('form');
  });

  it('accepts a phone number the customer gave', () => {
    expect(rules('Je note le 06 62 48 19 73, merci', { knownPhones: ['212662481973'], customerTexts: ['merci'] })).toEqual([]);
    expect(rules('Je note le 06 62 48 19 73, merci', { customerTexts: ['merci'] })).toContain('form');
  });

  it('reports every failure with a reason the model can act on', () => {
    const report = preSendCheck(input('Bijoux en or massif à 129 DH', { customerTexts: ['bonjour je voudrais la bague svp'] }));
    expect(report.passed).toBe(false);
    expect(report.failures.map((f) => f.rule)).toEqual(['banned_phrase', 'amount']);
    expect(report.failures[0]).toMatchObject({ phrase: 'or massif' });
    expect(report.failures[1]?.detail).toContain('129');
  });
});

describe('the fixed phrases of the order', () => {
  const darija = ['smiyti Khadija, ana f agadir', 'iyeh, confirmi'];
  it('are in her language and script, and pass the language check', () => {
    for (const [texts, fallback] of [[darija, 'french'], [['سلام، بغيت خاتم'], 'french'], [['Bonjour, je voudrais une bague'], 'darija_latin'], [['Hello, how much is the ring?'], 'french']] as const) {
      for (const phrase of [recapLeadPhrase([...texts], fallback), orderThanksPhrase([...texts], fallback)]) {
        expect(sameLanguage([...texts], phrase).ok, phrase).toBe(true);
      }
    }
  });
  it('follow her last message when she switches from French to darija', () => {
    expect(fixedPhraseLanguage(['Bonjour, je voudrais la bague soleil en taille 54', 'iyeh, confirmi wakha'], 'french')).toBe('darija_arabic');
  });
  it('say what they are for', () => {
    expect(recapLeadPhrase(darija, 'french')).toMatch(/[؀-ۿ]/);
    expect(orderThanksPhrase(darija, 'french')).toMatch(/شكرا/);
  });
});
