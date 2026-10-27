// NOT a test: the server the Flutter end-to-end scenario talks to (apps/app/test/e2e/live_scenario_test.dart starts it).
// It is the whole API on the local database, with a scripted model (nothing goes to OpenAI) and a fake Meta, plus a few
// control routes under /__e2e/ to script the model, make a customer write and look at what reached the fake Meta.
// Skipped unless E2E_SERVER=1, so `npm test` never runs it. It serves until it is stopped (SIGTERM).
import { writeFileSync } from 'node:fs';
import { Test } from '@nestjs/testing';
import { FastifyAdapter, type NestFastifyApplication } from '@nestjs/platform-fastify';
import { sql } from 'kysely';
import { describe, it } from 'vitest';
import { AppModule } from '../../src/app.module.js';
import { DatabaseService } from '../../src/database/database.service.js';
import { AiProvider } from '../../src/modules/ai/ai-provider.js';
import * as meta from '../fake-meta/payloads.js';
import { startFakeGraph } from '../fake-meta/graph-server.js';
import { FakeAiProvider, type FakeReply } from '../support/fake-ai.js';
import { TEST_APP_SECRET, useTestEnv } from '../support/env.js';
import { localSupabase } from '../support/supabase.js';

/** The demo shop's fictitious WhatsApp channel (supabase/seed.sql). */
const DEMO_PHONE_NUMBER_ID = '100000000000001';

describe.skipIf(!process.env.E2E_SERVER)('end-to-end server', () => {
  it('serves until stopped', async () => {
    useTestEnv({ queue: true });
    const supabase = localSupabase();
    const graph = await startFakeGraph('t');
    Object.assign(process.env, { WHATSAPP_ACCESS_TOKEN: 't', WHATSAPP_GRAPH_BASE_URL: graph.baseUrl, SUPABASE_URL: supabase.url, SUPABASE_SECRET_KEY: supabase.secretKey, USD_TO_DH: '10', CORS_ORIGINS: '' });
    const fake = new FakeAiProvider();
    fake.autoTone = true; // the background tone check must not take the replies scripted for the agent
    fake.autoTranslate = true; // nor the Arabic texts of a question, nor the darija versions of a learned question
    // Embeddings of the learned answers: a bag of words, so a question that shares words with the learned one is close to it.
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).overrideProvider(AiProvider).useValue(fake).compile();
    const app = moduleRef.createNestApplication<NestFastifyApplication>(new FastifyAdapter(), { rawBody: true });
    await app.init();
    const http = app.getHttpAdapter().getInstance();

    // Pushes scripted replies for the model, one per model call.
    http.post('/__e2e/script', async (request) => {
      fake.replies.push(...(request.body as FakeReply[]));
      return { queued: fake.replies.length };
    });
    // A customer writes to the demo shop's WhatsApp number.
    http.post('/__e2e/customer', async (request, reply) => {
      const { from, text } = request.body as { from: string; text: string };
      const { body, signature } = meta.sign(meta.text({ phoneNumberId: DEMO_PHONE_NUMBER_ID, from }, text), TEST_APP_SECRET);
      const response = await app.inject({ method: 'POST', url: '/webhooks/whatsapp', headers: { 'content-type': 'application/json', 'x-hub-signature-256': signature }, payload: body });
      return reply.code(response.statusCode).send({ status: response.statusCode });
    });
    // What reached the fake Meta, and what the model was last asked.
    const database = app.get(DatabaseService);
    http.get('/__e2e/state', async () => ({
      // Learned answers a job has not yet turned into their two vectors.
      unembedded: Number(
        (
          await database.db
            .selectFrom('knowledge_entries as e')
            .select((eb) => eb.fn.countAll().as('n'))
            .where('e.active', '=', true)
            .where(sql<boolean>`(select count(*) from public.knowledge_embeddings m where m.entry_id = e.id and m.shop_id = e.shop_id) < 2`)
            .executeTakeFirstOrThrow()
        ).n,
      ),
      sent: graph.sent.map((s) => s.body),
      modelCalls: fake.calls.length,
      // Every prompt the agent was given: background calls (the one-word tone check, summaries) may land after the last one.
      agentPrompts: fake.calls.map((call) => JSON.stringify((call as { prompt: unknown }).prompt)).filter((prompt) => prompt.includes('assistante de vente')),
      repliesLeft: fake.replies.length,
    }));
    await http.ready();

    await app.listen(0, '127.0.0.1');
    const address = app.getHttpServer().address();
    // Vitest holds console output back until the end: the port goes to a file the Flutter test waits for.
    if (process.env.E2E_PORT_FILE) writeFileSync(process.env.E2E_PORT_FILE, String(typeof address === 'object' && address ? address.port : ''));
    await new Promise<void>((resolve) => {
      process.once('SIGTERM', () => resolve());
      process.once('SIGINT', () => resolve());
    });
    await app.close();
    await graph.close();
  }, 24 * 3600_000);
});
