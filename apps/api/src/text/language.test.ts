import { describe, expect, it } from 'vitest';
import { replyLanguageFor, sameLanguage } from './language.js';

describe('replyLanguageFor', () => {
  it('follows her last message when she switches from French to darija', () => {
    expect(replyLanguageFor(['Bonjour, je voudrais la bague soleil en taille 54', 'iyeh, confirmi wakha'])).toContain('lettres ARABES');
  });
  it('names Arabic letters and French', () => {
    expect(replyLanguageFor(['سلام، بغيت خاتم ديال الذهب'])).toBe('en darija écrite en lettres arabes');
    expect(replyLanguageFor(['Bonjour, quel est le prix de la parure ?'])).toBe('en français');
  });
  it('says nothing when her words do not tell', () => {
    expect(replyLanguageFor(['ok'])).toBeNull();
  });
});

describe('sameLanguage', () => {
  it('follows her last message when she switches script or language', () => {
    const before = ['Bonjour, vous avez des bagues ?', 'Wakha, w chhal t7ayd l Agadir ?', 'Salam bghit bague soleil'];
    expect(sameLanguage([...before, 'شكرا، واش كاين اللون الفضي ؟'], 'Iyeh, kayn l-loun l-fidi.').ok).toBe(false);
    expect(sameLanguage([...before, 'شكرا، واش كاين اللون الفضي ؟'], 'نعم، كاين اللون الفضي.').ok).toBe(true);
    expect(sameLanguage(['Bonjour, vous avez des bagues ?', 'Wakha, w chhal t7ayd l Agadir ?'], 'La bague coûte 139 DH, et la livraison est de 19 DH pour vous.').ok).toBe(false);
  });

  it('accepts a darija reply that uses French shop words (bague, commande), validation 24/10/2026', () => {
    expect(sameLanguage(['Bch7al l bague soleil ?'], 'البيگ سوليل كاتجي 139 درهم، بغيتي نديرليك الطلب ؟').ok).toBe(true);
  });

  it('answers darija written in Latin letters in Arabic letters, never in Latin letters (owner, 25/10/2026)', () => {
    expect(sameLanguage(['Bch7al l bague soleil ?'], "Bghit n'3awd lik, la bague soleil katji 139 DH. Bghiti n'khdem lik commande ?").ok).toBe(false);
  });

  it('refuses French to a customer writing darija in Latin letters', () => {
    expect(sameLanguage(['smiyti Khadija, ana f agadir', 'iyeh, confirmi'], 'Merci Khadija, votre commande est bien confirmée, la boutique va vous contacter.').ok).toBe(false);
  });
});
