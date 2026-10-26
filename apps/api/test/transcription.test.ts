import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { ENV } from '../src/config/config.module.js';
import type { Env } from '../src/config/env.js';
import { AiProvider } from '../src/modules/ai/ai-provider.js';
import { AiRunsService } from '../src/modules/ai/ai-runs.service.js';
import { AiService } from '../src/modules/ai/ai.service.js';
import { BudgetService } from '../src/modules/ai/budget.service.js';
import { SalesAgentService } from '../src/modules/sales-agent/sales-agent.service.js';
import { SalesContextService } from '../src/modules/sales-agent/context/sales-context.service.js';
import { TranscribeFailedHandler, TranscribeHandler, TranslateHumanRequestHandler, TranslateMessageHandler, TranslateQuestionHandler, TranslateQuestionTrigger } from '../src/modules/transcription/transcribe.handler.js';
import { TranslationService } from '../src/modules/transcription/translation.service.js';
import { MediaStorageService } from '../src/modules/whatsapp/media-storage.service.js';
import { QueueService } from '../src/queue/queue.service.js';
import { EventsService } from '../src/events/events.service.js';
import { startBackend } from './support/app.js';
import { FakeAiProvider } from './support/fake-ai.js';
import { addProduct } from './support/fixtures.js';

const NOON = new Date('2026-10-23T12:00:00Z');

describe('voice notes and translations (fake models, local database)', () => {
  const fake = new FakeAiProvider();
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let transcribe: TranscribeHandler;
  let translate: TranslateMessageHandler;
  let translateQuestion: TranslateQuestionHandler;
  let translateRequest: TranslateHumanRequestHandler;
  let failed: TranscribeFailedHandler;
  let agent: SalesAgentService;
  let conversationId: string;
  const db = () => backend.database.db;
  const shopId = () => backend.shop.shopId;
  let clock = Date.parse('2026-10-23T11:00:00Z');
  let tick = 0;

  beforeAll(async () => {
    backend = await startBackend({ overrides: [{ provide: AiProvider, useValue: fake }] });
    const env = backend.get<Env>(ENV);
    const ai = new AiService(env, fake, backend.get(BudgetService), backend.database, backend.get(AiRunsService));
    const translation = new TranslationService(ai, backend.get(AiRunsService));
    const storage = { configured: false, download: async () => Buffer.alloc(8000, 1) } as unknown as MediaStorageService;
    transcribe = new TranscribeHandler(backend.database, ai, translation, storage, backend.get(QueueService));
    translate = new TranslateMessageHandler(backend.database, translation, backend.get(QueueService));
    translateQuestion = new TranslateQuestionHandler(backend.database, translation, backend.get(QueueService));
    translateRequest = new TranslateHumanRequestHandler(backend.database, translation, backend.get(QueueService));
    failed = new TranscribeFailedHandler(backend.database, backend.get(QueueService));
    agent = backend.get(SalesAgentService);
    const product = await addProduct(db(), shopId(), { name: 'Bague Soleil', price_dh: '99' });
    await db().insertInto('variants').values({ shop_id: shopId(), product_id: product.id, option1: 'Doré', option2: '54', stock: 5 }).execute();
  });
  afterAll(async () => {
    await db().deleteFrom('domain_events').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('escalations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await backend.stop();
  });
  beforeEach(async () => {
    fake.replies = [];
    fake.calls = [];
    fake.transcripts = [];
    fake.transcribeCalls = 0;
    await db().deleteFrom('escalations').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('ai_runs').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('daily_stats').where('shop_id', '=', shopId()).execute();
    await db().deleteFrom('conversations').where('shop_id', '=', shopId()).execute();
    await db().updateTable('shop_settings').set({ monthly_budget_dh: '1500' }).where('shop_id', '=', shopId()).execute();
    conversationId = (await db().insertInto('conversations').values({ shop_id: shopId(), customer_id: backend.shop.customerId }).returning('id').executeTakeFirstOrThrow()).id;
  });

  /** A voice note already stored (the file is there), as the download job leaves it. */
  async function voiceNote(options: { ageSeconds?: number; withFile?: boolean } = {}): Promise<string> {
    const row = await db()
      .insertInto('messages')
      .values({
        shop_id: shopId(),
        conversation_id: conversationId,
        kind: 'voice',
        sender: 'customer',
        media_path: options.withFile === false ? null : `${shopId()}/${conversationId}/voice-${clock}.ogg`,
        created_at: new Date(Date.now() - (options.ageSeconds ?? 1) * 1000 + (tick += 1)),
      })
      .returning('id')
      .executeTakeFirstOrThrow();
    return row.id;
  }
  const load = (id: string) => db().selectFrom('messages').selectAll().where('id', '=', id).executeTakeFirstOrThrow();
  const runs = () => db().selectFrom('ai_runs').select(['purpose', 'model', 'cost_dh', 'input_tokens']).where('shop_id', '=', shopId()).orderBy('created_at').execute();

  describe('transcription', () => {
    it('writes what she said, translates it for the seller and prices both', async () => {
      const id = await voiceNote();
      fake.transcripts.push({ text: 'سلام، بغيت خاتم ديال الذهب، شحال الثمن؟', durationInSeconds: 6.4 }, { text: 'سلام، بغيت خاتم ديال الذهب، شحال الثمن؟', durationInSeconds: 6.4 });
      fake.replies.push({ text: 'Salam, je souhaite une bague en or, quel est le prix ?', usage: { input: 80, output: 15 } });
      await transcribe.handle({ messageId: id });
      const message = await load(id);
      expect(message).toMatchObject({ transcript: 'سلام، بغيت خاتم ديال الذهب، شحال الثمن؟', translation_fr: 'Salam, je souhaite une bague en or, quel est le prix ?', duration_seconds: 6 });
      expect(message.payload).not.toHaveProperty('transcript_uncertain');
      const journal = await runs();
      expect(journal.map((r) => r.purpose)).toEqual(['transcription', 'transcription', 'translation']);
      // 6.4 s at USD 0.003 per minute, 10 DH per USD
      expect(Number(journal[0]?.cost_dh)).toBeCloseTo((6.4 / 60) * 0.003 * 10, 4);
    });

    it('does not translate French', async () => {
      const id = await voiceNote();
      fake.transcripts.push({ text: 'Bonjour, je voudrais connaître le prix de la parure Lune', durationInSeconds: 5 }, { text: 'Bonjour, je voudrais connaître le prix de la parure Lune', durationInSeconds: 5 });
      await transcribe.handle({ messageId: id });
      expect((await load(id)).translation_fr).toBeNull();
      expect((await runs()).map((r) => r.purpose)).toEqual(['transcription', 'transcription']);
    });

    it('marks an inaudible voice note as doubtful instead of guessing', async () => {
      const id = await voiceNote();
      fake.transcripts.push({ text: 'Thank you for watching!', durationInSeconds: 12 });
      await transcribe.handle({ messageId: id });
      const message = await load(id);
      expect(message.payload).toMatchObject({ transcript_uncertain: 'known_noise' });
      expect(message.translation_fr).toBeNull();
    });

    it('does it once: a replayed job changes nothing', async () => {
      const id = await voiceNote();
      fake.transcripts.push({ text: 'Bonjour, je voudrais connaître le prix de la parure Lune', durationInSeconds: 5 }, { text: 'Bonjour, je voudrais connaître le prix de la parure Lune', durationInSeconds: 5 });
      await transcribe.handle({ messageId: id });
      await transcribe.handle({ messageId: id });
      expect(fake.transcribeCalls).toBe(2);
    });

    it('trusts only the plain pass about silence: the hinted pass is never asked', async () => {
      // Measured on the real model: with the hint, 4 s of silence come back as « salam, kayn chi bijoux jdod ? … ».
      const id = await voiceNote();
      fake.transcripts.push({ text: '', durationInSeconds: 4 }, { text: 'salam, kayn chi bijoux jdod ? wach kayn livraison ?', durationInSeconds: 4 });
      await transcribe.handle({ messageId: id });
      const message = await load(id);
      expect(fake.transcribeCalls).toBe(1);
      expect(message.payload).toMatchObject({ transcript_uncertain: 'empty' });
      expect(message.transcript).toBe('');
    });

    it('keeps the hinted pass when it only fixes words', async () => {
      const id = await voiceNote();
      fake.transcripts.push({ text: 'سلام، بغيت خاتم ديال التهب، شحال الثمن دياله؟', durationInSeconds: 4 }, { text: 'سلام، بغيت خاتم ديال الذهب، شحال الثمن ديالو؟', durationInSeconds: 4 });
      fake.replies.push({ text: 'Salam, je voudrais une bague en or, quel est son prix ?', usage: { input: 80, output: 15 } });
      await transcribe.handle({ messageId: id });
      expect((await load(id)).transcript).toBe('سلام، بغيت خاتم ديال الذهب، شحال الثمن ديالو؟');
    });

    it('keeps the plain pass when the hinted one says something else', async () => {
      const id = await voiceNote();
      fake.transcripts.push({ text: 'Salam, wakha', durationInSeconds: 2 }, { text: "Salut, j'ai vu tes bijoux, peux-tu me dire les prix et comment se passe la livraison ?", durationInSeconds: 2 });
      fake.replies.push({ text: "Salam, d'accord", usage: { input: 40, output: 5 } });
      await transcribe.handle({ messageId: id });
      expect((await load(id)).transcript).toBe('Salam, wakha');
    });

    it('waits for the file, and ignores what is not a voice note', async () => {
      const noFile = await voiceNote({ withFile: false });
      await transcribe.handle({ messageId: noFile });
      expect(fake.transcribeCalls).toBe(0);
    });

    it('does not transcribe when the monthly budget is used up, and says so', async () => {
      const id = await voiceNote();
      await db().updateTable('shop_settings').set({ monthly_budget_dh: '0' }).where('shop_id', '=', shopId()).execute();
      await transcribe.handle({ messageId: id });
      expect(fake.transcribeCalls).toBe(0);
      expect((await load(id)).payload).toMatchObject({ transcript_failed: 'budget_exceeded' });
    });

    it('leaves a trace when all retries fail', async () => {
      const id = await voiceNote();
      await failed.handle({ messageId: id });
      expect((await load(id)).payload).toMatchObject({ transcript_failed: expect.any(String) });
    });
  });

  describe('translation of a text message', () => {
    const text = async (body: string) =>
      (await db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'text', sender: 'customer', body, created_at: new Date((clock += 1000)) }).returning('id').executeTakeFirstOrThrow()).id;

    it('translates darija for the seller, but not clear French', async () => {
      const darija = await text('salam, bghit bague dyal dahab, chhal taman ?');
      const arabic = await text('سلام بغيت خاتم');
      const french = await text('Bonjour, je voudrais connaître le prix de la bague svp');
      fake.replies.push({ text: 'Bonjour, je veux une bague en or, combien ?', usage: { input: 50, output: 10 } }, { text: 'Bonjour, je voudrais une bague', usage: { input: 50, output: 10 } });
      for (const id of [darija, arabic, french]) await translate.handle({ messageId: id });
      expect((await load(darija)).translation_fr).toBe('Bonjour, je veux une bague en or, combien ?');
      expect((await load(arabic)).translation_fr).toBe('Bonjour, je voudrais une bague');
      expect((await load(french)).translation_fr).toBeNull();
      expect((await runs()).map((r) => r.purpose)).toEqual(['translation', 'translation']);
    });
  });

  describe('translation of a question of the AI', () => {
    const question = async () =>
      (await db().insertInto('escalations').values({ shop_id: shopId(), conversation_id: conversationId, reason: 'unknown', question: 'wach kayn l’garantie ?', question_fr: 'Y a-t-il une garantie ?', summary: 'test' } as never).returning('id').executeTakeFirstOrThrow()).id;
    const arabicOf = async (id: string) => (await db().selectFrom('escalations').select(['question_ar', 'summary_ar']).where('id', '=', id).executeTakeFirstOrThrow());

    it('writes the question in Arabic once, so the app in Arabic can show it', async () => {
      const id = await question();
      expect(await arabicOf(id)).toEqual({ question_ar: null, summary_ar: null });
      fake.replies.push({ text: 'هل هناك ضمان؟', usage: { input: 50, output: 10 } }, { text: 'اختبار', usage: { input: 50, output: 10 } });
      await translateQuestion.handle({ escalationId: id });
      expect(await arabicOf(id)).toEqual({ question_ar: 'هل هناك ضمان؟', summary_ar: 'اختبار' });
      expect(JSON.stringify(fake.calls[0])).toContain('Y a-t-il une garantie ?');
      // Delivered twice, translated once.
      await translateQuestion.handle({ escalationId: id });
      expect(fake.calls).toHaveLength(2);
      expect((await runs()).map((r) => r.purpose)).toEqual(['translation', 'translation']);
    });

    it('does nothing for a question that is gone', async () => {
      await translateQuestion.handle({ escalationId: '00000000-0000-4000-8000-000000000000' });
      expect(fake.calls).toHaveLength(0);
    });

    it('writes the summary of a request for a human in Arabic once', async () => {
      const id = (await db().insertInto('human_requests').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'complaint', summary: 'Bracelet reçu cassé.' }).returning('id').executeTakeFirstOrThrow()).id;
      fake.replies.push({ text: 'وصل السوار مكسورًا.', usage: { input: 50, output: 10 } });
      await translateRequest.handle({ requestId: id });
      await translateRequest.handle({ requestId: id });
      expect((await db().selectFrom('human_requests').select('summary_ar').where('id', '=', id).executeTakeFirstOrThrow()).summary_ar).toBe('وصل السوار مكسورًا.');
      expect(fake.calls).toHaveLength(1);
      await db().deleteFrom('human_requests').where('id', '=', id).execute();
    });

    it('a new question or request queues its translation, once per row', async () => {
      const queued: unknown[][] = [];
      const jobs = { enqueue: async (...args: unknown[]) => void queued.push(args) } as unknown as QueueService;
      const trigger = new TranslateQuestionTrigger(jobs, backend.get(EventsService));
      const event = (type: string, subjectId: string) => ({ type, subjectId, payload: {} }) as never;
      await trigger.handle(event('EscalationCreated', 'e-1'));
      await trigger.handle(event('HumanRequestCreated', 'h-1'));
      expect(queued).toEqual([
        ['translate-question', { escalationId: 'e-1' }, { singletonKey: 'e-1' }],
        ['translate-human-request', { requestId: 'h-1' }, { singletonKey: 'h-1' }],
      ]);
    });
  });

  describe('the agent and voice notes', () => {
    const say = (body: string) =>
      db().insertInto('messages').values({ shop_id: shopId(), conversation_id: conversationId, kind: 'text', sender: 'customer', body, created_at: new Date((clock += 1000)) }).execute();

    it('waits for the transcript of a voice note, then reads it', async () => {
      const id = await voiceNote();
      expect(await agent.runTurn(shopId(), conversationId, new Date())).toEqual({ status: 'skipped', reason: 'waiting_transcription' });
      expect(fake.calls).toHaveLength(0);
      // Two passes: plain, then with the hint.
      fake.transcripts.push({ text: 'salam, bghit bague dyal dahab, chhal taman dyalha ?', durationInSeconds: 5 }, { text: 'salam, bghit bague dyal dahab, chhal taman dyalha ?', durationInSeconds: 5 });
      fake.replies.push({ text: 'Bonjour, une bague en or, quel prix ?', usage: { input: 50, output: 10 } });
      await transcribe.handle({ messageId: id });
      fake.replies.push({ text: 'سلام ! بغيتي الخاتم ب 99 درهم ؟', usage: { input: 3000, output: 12 } });
      const outcome = await agent.runTurn(shopId(), conversationId, new Date());
      expect(outcome.status).toBe('replied');
      expect(JSON.stringify(fake.calls.at(-1))).toContain('[Vocal] salam, bghit bague dyal dahab');
    });

    it('does not wait forever: after 90 seconds it answers and asks her to write', async () => {
      await voiceNote({ ageSeconds: 120 });
      fake.replies.push({ text: 'Salam ! Ma sma3tch mezyan, 3afak kteb liya.', usage: { input: 3000, output: 12 } });
      const outcome = await agent.runTurn(shopId(), conversationId, new Date());
      expect(outcome.status).toBe('replied');
      expect(JSON.stringify(fake.calls.at(-1))).toContain('Vocal que tu n');
    });

    it('does not wait for a voice note that could not be downloaded', async () => {
      const id = await voiceNote({ withFile: false });
      await db().updateTable('messages').set({ payload: JSON.stringify({ media_error: 'the media is too large' }) }).where('id', '=', id).execute();
      fake.replies.push({ text: 'Salam ! Kteb liya 3afak.', usage: { input: 3000, output: 12 } });
      expect((await agent.runTurn(shopId(), conversationId, new Date())).status).toBe('replied');
    });

    it('tells the model a doubtful voice note is doubtful, and keeps it out of the language check', async () => {
      const id = await voiceNote();
      fake.transcripts.push({ text: 'Thank you for watching!', durationInSeconds: 12 });
      await transcribe.handle({ messageId: id });
      await say('salam');
      fake.replies.push({ text: 'Salam ! Ma fhemtch lvocal, 3afak 3awd.', usage: { input: 3000, output: 12 } });
      const context = await backend.get(SalesContextService).build(db(), shopId(), conversationId, { now: NOON });
      const turns = JSON.stringify(context.messages);
      expect(turns).toContain('Vocal peu clair');
      expect(context.customerTexts).toEqual(['salam']);
    });
  });
});
