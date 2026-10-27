import { describe, expect, it } from 'vitest';
import { formatRecap } from './recap-text.js';

describe('the order summary as text', () => {
  it('lists the lines, the total, the address and the question', () => {
    const text = formatRecap({
      lines: [{ label: 'Parure Lune · Doré', amount: '199 DH' }, { label: 'التوصيل Agadir · 24 س', amount: '19 DH' }],
      total: '218 DH',
      address: 'Khadija Elalami · Hay Salam · Agadir · +212662481973',
      note: 'فتح الباكي مسموح',
      question: 'واش نأكدو الطلب؟',
    });
    expect(text).toBe(
      ['ملخص الطلب ديالكم :', '• Parure Lune · Doré : 199 DH', '• التوصيل Agadir · 24 س : 19 DH', 'المجموع : 218 DH', 'التوصيل ل : Khadija Elalami · Hay Salam · Agadir · +212662481973', 'فتح الباكي مسموح', '', 'واش نأكدو الطلب؟'].join('\n'),
    );
  });
});
