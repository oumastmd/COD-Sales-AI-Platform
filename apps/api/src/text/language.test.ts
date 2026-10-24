import { describe, expect, it } from 'vitest';
import { replyLanguageFor, sameLanguage } from './language.js';

describe('replyLanguageFor', () => {
  it('follows her last message when she switches from French to darija', () => {
    expect(replyLanguageFor(['Bonjour, je voudrais la bague soleil en taille 54', 'iyeh, confirmi wakha'])).toContain('darija marocaine écrite en lettres latines');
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
  it('accepts a darija reply that uses French shop words (bague, commande), validation 24/10/2026', () => {
    expect(sameLanguage(['Bch7al l bague soleil ?'], "Bghit n'3awd lik, la bague soleil katji 139 DH. Bghiti n'khdem lik commande ?").ok).toBe(true);
  });

  it('refuses French to a customer writing darija in Latin letters', () => {
    expect(sameLanguage(['smiyti Khadija, ana f agadir', 'iyeh, confirmi'], 'Merci Khadija, votre commande est bien confirmée, la boutique va vous contacter.').ok).toBe(false);
  });
});
