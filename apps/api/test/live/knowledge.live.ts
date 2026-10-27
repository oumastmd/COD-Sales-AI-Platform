import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { KnowledgeService } from '../../src/modules/knowledge/knowledge.service.js';
import { startBackend } from '../support/app.js';

describe('real OpenAI: finding a learned answer from a question asked another way', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let knowledge: KnowledgeService;
  const shopId = () => backend.shop.shopId;
  beforeAll(async () => {
    backend = await startBackend();
    knowledge = backend.get(KnowledgeService);
    const db = backend.database.db;
    await db.insertInto('knowledge_entries').values([
      { shop_id: shopId(), question: "Est-ce que la couleur des bijoux part avec l'eau ?", answer: "Évitez l'eau, le parfum et la crème." },
      { shop_id: shopId(), question: 'Livrez-vous le week-end ?', answer: 'Oui, le samedi.' },
      { shop_id: shopId(), question: 'Puis-je payer par carte bancaire ?', answer: 'Non, uniquement à la livraison.' },
    ]).execute();
    await knowledge.embedPending(shopId());
  });
  afterAll(async () => {
    await backend.database.db.deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await backend.stop();
  });

  /** Her words only: the platform no longer translates what customers write. */
  const ask = async (...texts: string[]) => (await knowledge.search(shopId(), texts)).map((f) => `${f.similarity.toFixed(2)} ${f.question}`);

  it('finds the answer to a question asked in darija (Latin or Arabic letters), French, English or standard Arabic, and keeps quiet for an unrelated question', async () => {
    const results = {
      french: await ask('ça noircit si je me douche avec ?'),
      english: await ask('does the color fade if it gets wet?'),
      darijaLatin: await ask('wach kayt7ayd lon dyal bague ila dkhlt m3ah l lma ?'),
      darijaArabic: await ask('واش اللون كيمشي ملي كندخل الماء؟'),
      standardArabic: await ask('هل يزول اللون عند ملامسة الماء؟'),
      weekendLatin: await ask('wach katwaslo nhar sebt w l7ed ?'),
      weekendArabic: await ask('واش كتوصلو نهار السبت والأحد؟'),
      cardLatin: await ask('wach nqder nkhles b carte bancaire ?'),
      cardArabic: await ask('واش نقدر نخلص بالبطاقة البنكية؟'),
      unrelatedLatin: await ask('chhal taman dyal bague f casablanca ?'),
      unrelatedArabic: await ask('شحال ثمن الخاتم فالدار البيضاء؟'),
    };
    console.log(JSON.stringify(results, null, 1));
    for (const asked of [results.french, results.english, results.darijaLatin, results.darijaArabic, results.standardArabic]) expect(asked[0]).toContain('couleur');
    for (const asked of [results.weekendLatin, results.weekendArabic]) expect(asked[0]).toContain('week-end');
    for (const asked of [results.cardLatin, results.cardArabic]) expect(asked[0]).toContain('carte bancaire');
    // Nothing close: no answer, or a weak hint at most (the agent is told to use an answer only if it matches; the darija words of the
    // Latin versions bring a little noise, so a score under 0.45 is tolerated).
    for (const asked of [results.unrelatedLatin, results.unrelatedArabic]) for (const line of asked) expect(Number(line.split(' ')[0])).toBeLessThan(0.45);
  });
});
