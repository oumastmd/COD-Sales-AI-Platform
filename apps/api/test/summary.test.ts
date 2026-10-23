import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { ENV } from '../src/config/config.module.js';
import type { Env } from '../src/config/env.js';
import { AiRunsService } from '../src/modules/ai/ai-runs.service.js';
import { AiService } from '../src/modules/ai/ai.service.js';
import { BudgetService } from '../src/modules/ai/budget.service.js';
import { SummarizeConversationHandler } from '../src/modules/sales-agent/summarize-conversation.handler.js';
import { QueueService } from '../src/queue/queue.service.js';
import { startBackend } from './support/app.js';
import { FakeAiProvider } from './support/fake-ai.js';

describe('conversation summary job (fake model, local database)', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let fake: FakeAiProvider;
  let handler: SummarizeConversationHandler;
  let conversationId: string;
  const db = () => backend.database.db;
  const shopId = () => backend.shop.shopId;
  let clock = Date.parse('2026-10-23T10:00:00Z');

  beforeAll(async () => {
    backend = await startBackend();
    const env = backend.get<Env>(ENV);
    fake = new FakeAiProvider(env);
    const ai = new AiService(env, fake, backend.get(BudgetService), backend.database, backend.get(AiRunsService));
    handler = new SummarizeConversationHandler(backend.database, ai, backend.get(AiRunsService), backend.get(QueueService));
    const conversation = await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow();
    conversationId = conversation.id;
  });
  afterAll(async () => backend.stop());
  beforeEach(async () => {
    fake.replies = [];
    fake.calls = [];
    await db().deleteFrom('messages').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().updateTable('conversations').set({ summary: null, summary_until_seq: null }).where('id', '=', conversationId).execute();
  });

  async function talk(count: number): Promise<void> {
    for (let i = 1; i <= count; i++) {
      await db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'text', sender: i % 2 ? 'customer' : 'ai', body: `message ${i}`, created_at: new Date((clock += 1000)) }).execute();
    }
  }
  const conversation = () => db().selectFrom('conversations').select(['summary', 'summary_until_seq']).where('id', '=', conversationId).executeTakeFirstOrThrow();

  it('does nothing while the conversation fits in the prompt', async () => {
    await talk(19); // 9 messages older than the last 10: not enough
    await handler.handle({ shopId: shopId(), conversationId });
    expect(fake.calls).toHaveLength(0);
    expect((await conversation()).summary).toBeNull();
  });

  it('summarizes what is older than the prompt window, and records the run', async () => {
    await talk(25); // 15 older messages
    fake.replies.push({ text: 'La cliente veut une bague dorée taille 54.', usage: { input: 400, output: 30 } });
    await handler.handle({ shopId: shopId(), conversationId });
    const row = await conversation();
    expect(row.summary).toBe('La cliente veut une bague dorée taille 54.');
    const covered = await db().selectFrom('messages').select('seq').where('shop_id', '=', shopId()).orderBy('seq').limit(15).execute();
    expect(Number(row.summary_until_seq)).toBe(Number(covered.at(-1)?.seq));
    const sent = JSON.stringify(fake.calls[0]);
    expect(sent).toContain('message 15');
    expect(sent).not.toContain('message 16');
    const run = await db().selectFrom('ai_runs').selectAll().where('shop_id', '=', shopId()).executeTakeFirstOrThrow();
    expect(run).toMatchObject({ purpose: 'summary', conversation_id: conversationId, sandbox: false });
  });

  it('does nothing when replayed, and covers only the new messages afterwards', async () => {
    await talk(25);
    fake.replies.push({ text: 'Premier résumé.', usage: { input: 400, output: 30 } });
    await handler.handle({ shopId: shopId(), conversationId });
    await handler.handle({ shopId: shopId(), conversationId });
    expect(fake.calls).toHaveLength(1);
    await talk(10); // 10 more older messages now
    fake.replies.push({ text: 'Second résumé.', usage: { input: 400, output: 30 } });
    await handler.handle({ shopId: shopId(), conversationId });
    expect((await conversation()).summary).toBe('Second résumé.');
    expect(JSON.stringify(fake.calls[1])).toContain('Premier résumé.');
  });

  it('skips quietly when the budget is used up', async () => {
    await talk(25);
    await db().updateTable('shop_settings').set({ monthly_budget_dh: '0' }).where('shop_id', '=', shopId()).execute();
    await handler.handle({ shopId: shopId(), conversationId });
    expect(fake.calls).toHaveLength(0);
    expect((await conversation()).summary).toBeNull();
    await db().updateTable('shop_settings').set({ monthly_budget_dh: '1500' }).where('shop_id', '=', shopId()).execute();
  });
});
