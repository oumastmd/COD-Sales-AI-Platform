import { describe, expect, it } from 'vitest';
import { formatRecap } from './recap-text.js';

describe('the order summary as text', () => {
  it('lists the lines, the total, the address and the question', () => {
    const text = formatRecap({
      lines: [{ label: 'Parure Lune · Doré', amount: '199 DH' }, { label: 'Livraison Agadir · 24 h', amount: '19 DH' }],
      total: '218 DH',
      address: 'Khadija Elalami · Hay Salam · Agadir · +212662481973',
      note: 'Ouverture du colis autorisée',
      question: 'Wach nconfirmi lik ?',
    });
    expect(text).toBe(
      ['Récapitulatif de votre commande :', '• Parure Lune · Doré : 199 DH', '• Livraison Agadir · 24 h : 19 DH', 'Total : 218 DH', 'Livraison à : Khadija Elalami · Hay Salam · Agadir · +212662481973', 'Ouverture du colis autorisée', '', 'Wach nconfirmi lik ?'].join('\n'),
    );
  });
});
