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

  /** Her words, then (as the translation job gives them) their French translation. */
  const ask = async (...texts: string[]) => (await knowledge.search(shopId(), texts)).map((f) => `${f.similarity.toFixed(2)} ${f.question}`);

  it('finds the answer in French, darija and Arabic, and keeps quiet for an unrelated question', async () => {
    const results = {
      french: await ask('ça noircit si je me douche avec ?'),
      darija: await ask('wach kayt7ayd lon dyal bague ila dkhlt m3ah l lma ?', 'Est-ce que la couleur de la bague disparaît si elle est en contact avec l\'eau ?'),
      arabic: await ask('واش اللون كيمشي ملي كندخل الماء؟'),
      weekend: await ask('wach kat7ato f sebt w lhad ?'),
      weekendWithTranslation: await ask('wach kat7ato f sebt w lhad ?', 'Livrez-vous le samedi et le dimanche ?'),
      unrelated: await ask('chhal taman dyal bague f casablanca ?', 'Quel est le prix de la bague à Casablanca ?'),
    };
    console.log(JSON.stringify(results, null, 1));
    expect(results.french[0]).toContain('couleur');
    expect(results.darija[0]).toContain('couleur');
    expect(results.arabic[0]).toContain('couleur');
    expect(results.weekendWithTranslation[0]).toContain('week-end');
    // Nothing close enough: no answer is offered (an offered one is only a hint, but a weak hint is noise).
    expect(results.unrelated).toEqual([]);
  });
});
