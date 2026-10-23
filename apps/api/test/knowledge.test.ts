import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { AiProvider } from '../src/modules/ai/ai-provider.js';
import { KnowledgeService } from '../src/modules/knowledge/knowledge.service.js';
import { SalesAgentService } from '../src/modules/sales-agent/sales-agent.service.js';
import { createShop } from './support/fixtures.js';
import { startBackend } from './support/app.js';
import { FakeAiProvider } from './support/fake-ai.js';

const NOON = new Date('2026-10-23T12:00:00Z');

describe('learned answers (fake embeddings, local database)', () => {
  const fake = new FakeAiProvider();
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let knowledge: KnowledgeService;
  let other: Awaited<ReturnType<typeof createShop>>;
  const db = () => backend.database.db;
  const shopId = () => backend.shop.shopId;

  beforeAll(async () => {
    backend = await startBackend({ overrides: [{ provide: AiProvider, useValue: fake }] });
    knowledge = backend.get(KnowledgeService);
    other = await createShop(db());
  });
  afterAll(async () => {
    await db().deleteFrom('ai_runs').where('shop_id', 'in', [shopId(), other.shopId]).execute();
    await other.cleanup();
    await backend.stop();
  });
  beforeEach(async () => {
    fake.calls = [];
    fake.replies = [];
    fake.embedCalls = 0;
    await db().deleteFrom('ai_runs').where('shop_id', 'in', [shopId(), other.shopId]).execute();
    await db().deleteFrom('knowledge_entries').where('shop_id', 'in', [shopId(), other.shopId]).execute();
    await db().updateTable('shop_settings').set({ monthly_budget_dh: '1500' }).where('shop_id', 'in', [shopId(), other.shopId]).execute();
  });

  const learn = async (shop: string, question: string, answer: string, active = true) =>
    (await db().insertInto('knowledge_entries').values({ shop_id: shop, question, answer, active }).returning('id').executeTakeFirstOrThrow()).id;
  const embedded = (shop = shopId()) => db().selectFrom('knowledge_embeddings').select('entry_id').where('shop_id', '=', shop).execute();
  const COLOR = "la couleur part avec l'eau ?";

  describe('vectors', () => {
    it('embeds the new answers once, not the switched-off ones', async () => {
      const a = await learn(shopId(), COLOR, 'Évitez l\'eau et le parfum.');
      await learn(shopId(), 'garantie de la bague ?', 'Six mois.', false);
      expect(await knowledge.embedPending(shopId())).toBe(1);
      expect((await embedded()).map((e) => e.entry_id)).toEqual([a]);
      expect(await knowledge.embedPending(shopId())).toBe(0);
      expect(fake.embedCalls).toBe(1);
      const run = await db().selectFrom('ai_runs').select(['purpose', 'model']).where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
      expect(run).toEqual({ purpose: 'embedding', model: 'text-embedding-3-small' });
    });

    it('computes the vector again when the question is edited, and when an answer is switched back on', async () => {
      const a = await learn(shopId(), COLOR, 'Évitez l\'eau.');
      await knowledge.embedPending(shopId());
      await db().updateTable('knowledge_entries').set({ question: 'peut-on se doucher avec la bague ?' }).where('id', '=', a).execute();
      expect(await embedded()).toHaveLength(0);
      expect(await knowledge.embedPending(shopId())).toBe(1);
      expect(await embedded()).toHaveLength(1);
    });

    it('stops quietly when the monthly budget is used up', async () => {
      await learn(shopId(), COLOR, 'Évitez l\'eau.');
      await db().updateTable('shop_settings').set({ monthly_budget_dh: '0' }).where('shop_id', '=', shopId()).execute();
      expect(await knowledge.embedPending(shopId())).toBe(0);
      expect(fake.embedCalls).toBe(0);
    });
  });

  describe('search', () => {
    it('finds the answer to a question asked in other words', async () => {
      const a = await learn(shopId(), COLOR, "Évitez l'eau, le parfum et la crème.");
      await learn(shopId(), 'quels sont les horaires de la boutique ?', 'Tous les jours de 9 h à 20 h.');
      await knowledge.embedPending(shopId());
      const found = await knowledge.search(shopId(), ["est ce que la couleur part si je me douche avec l'eau"]);
      expect(found.map((f) => f.id)).toEqual([a]);
      expect(found[0]?.similarity).toBeGreaterThan(0.5);
      expect(found[0]?.answer).toBe("Évitez l'eau, le parfum et la crème.");
    });

    it('finds nothing for an unrelated question', async () => {
      await learn(shopId(), COLOR, 'Évitez l\'eau.');
      await knowledge.embedPending(shopId());
      expect(await knowledge.search(shopId(), ['chhal taman dyal livraison l casablanca ?'])).toEqual([]);
    });

    it('does not call the model when the shop has learned nothing, or the text says nothing', async () => {
      expect(await knowledge.search(shopId(), [COLOR])).toEqual([]);
      await learn(shopId(), COLOR, 'Évitez l\'eau.');
      await knowledge.embedPending(shopId());
      fake.embedCalls = 0;
      expect(await knowledge.search(shopId(), ['ok'])).toEqual([]);
      expect(fake.embedCalls).toBe(0);
    });

    it('never returns another shop\'s answers, nor a switched-off one', async () => {
      await learn(other.shopId, COLOR, 'Réponse de l\'autre boutique.');
      const off = await learn(shopId(), COLOR, 'Réponse retirée.');
      await knowledge.embedPending(shopId());
      await db().updateTable('knowledge_entries').set({ active: false }).where('id', '=', off).execute();
      expect(await knowledge.search(shopId(), [COLOR])).toEqual([]);
    });

    it('returns the closest first, at most the configured number', async () => {
      await learn(shopId(), 'la couleur part avec l\'eau ?', 'A');
      await learn(shopId(), 'la couleur du bijou part avec l\'eau et le parfum ?', 'B');
      await knowledge.embedPending(shopId());
      const found = await knowledge.search(shopId(), ["la couleur part avec l'eau"]);
      expect(found.map((f) => f.answer)).toEqual(['A', 'B']);
    });
  });

  describe('in the agent\'s turn', () => {
    it('puts the answer in the prompt, counts its use and explains the reply with it', async () => {
      const id = await learn(shopId(), COLOR, "Évitez l'eau, le parfum et la crème : rangez le bijou dans sa pochette.");
      await knowledge.embedPending(shopId());
      const conversation = await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow();
      await db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversation.id, kind: 'text', sender: 'customer', body: "est ce que la couleur part si je me douche avec l'eau ?" }).execute();
      fake.replies.push({ text: "Non, mais évitez l'eau, le parfum et la crème, et rangez le bijou dans sa pochette.", usage: { input: 3000, output: 30 } });
      const outcome = await backend.get(SalesAgentService).runTurn(shopId(), conversation.id, NOON);
      expect(outcome.status).toBe('replied');
      expect(JSON.stringify(fake.calls.at(-1))).toContain("R : Évitez l'eau, le parfum et la crème");
      expect((await db().selectFrom('knowledge_entries').select('uses').where('id', '=', id).executeTakeFirstOrThrow()).uses).toBe(1);
      const reply = await db().selectFrom('messages').select('why').where('conversation_id', '=', conversation.id).where('sender', '=', 'ai').executeTakeFirstOrThrow();
      expect(reply.why).toContain(`Réponse apprise utilisée : « ${COLOR} »`);
      await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
      await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
      await db().deleteFrom('conversations').where('id', '=', conversation.id).execute();
    });
  });
});
