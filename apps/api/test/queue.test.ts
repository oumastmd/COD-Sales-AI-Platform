import { Injectable, type OnModuleInit } from '@nestjs/common';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { DeliveredEvent, EventSubscriber } from '../src/events/event-subscriber.js';
import { EventsService } from '../src/events/events.service.js';
import { ConversationsService } from '../src/modules/conversations/conversations.service.js';
import type { JobHandler } from '../src/queue/job-handler.js';
import { QueueService } from '../src/queue/queue.service.js';
import { startBackend } from './support/app.js';

const wait = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));
async function until(check: () => Promise<boolean>, timeoutMs = 15_000): Promise<void> {
  const start = Date.now();
  while (!(await check())) {
    if (Date.now() - start > timeoutMs) throw new Error('timed out');
    await wait(200);
  }
}

// A job that fails twice, then works: proves the retries.
const attempts: number[] = [];
@Injectable()
class FlakyHandler implements JobHandler, OnModuleInit {
  readonly queue = 'test-flaky';
  readonly queueOptions = { retryDelay: 1, retryBackoff: true, retryDelayMax: 2 } as const;
  readonly workOptions = { pollingIntervalSeconds: 0.5 };
  constructor(private readonly jobs: QueueService) {}
  onModuleInit() {
    this.jobs.register(this);
  }
  async handle() {
    attempts.push(Date.now());
    if (attempts.length < 3) throw new Error('boom');
  }
}

describe('job queue (local database)', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  const received: string[] = [];

  beforeAll(async () => {
    backend = await startBackend({ queue: true, providers: [FlakyHandler] });
    const subscriber: EventSubscriber = {
      name: 'test',
      types: ['TestEvent'],
      handle: async (event: DeliveredEvent) => {
        received.push(event.id);
      },
    };
    backend.get(EventsService).subscribe(subscriber);
  });
  afterAll(() => backend.stop());

  const conversationEvents = (conversationId: string) =>
    backend.database.db.selectFrom('domain_events').select('id').where('subject_id', '=', conversationId).where('type', '=', 'ConversationReadyForAgent').execute();

  it('turns three quick messages into one conversation-turn job', async () => {
    const conversations = backend.get(ConversationsService);
    const conversationId = '00000000-0000-4000-8000-0000000000c1';
    for (let i = 0; i < 3; i++) {
      await conversations.scheduleTurn(backend.shop.shopId, conversationId);
      await wait(300);
    }
    await until(async () => (await conversationEvents(conversationId)).length > 0);
    await wait(2500);
    expect(await conversationEvents(conversationId)).toHaveLength(1);
  });

  it('delivers a recorded event once, in the background', async () => {
    const events = backend.get(EventsService);
    const id = await backend.database.transaction((tx) =>
      events.record(tx, { shopId: backend.shop.shopId, type: 'TestEvent', actor: 'system', subjectType: 'order', subjectId: '00000000-0000-4000-8000-0000000000d1' }),
    );
    await events.requestDelivery();
    await until(async () => received.includes(id));
    await wait(1500);
    expect(received.filter((r) => r === id)).toHaveLength(1);
    const row = await backend.database.db.selectFrom('domain_events').select('delivered_at').where('id', '=', id).executeTakeFirstOrThrow();
    expect(row.delivered_at).not.toBeNull();
  });

  it('replays a job that fails until it works', async () => {
    await backend.get(QueueService).enqueue('test-flaky');
    await until(async () => attempts.length >= 3, 25_000);
    expect(attempts).toHaveLength(3);
  }, 30_000);

  it('loses nothing when the server restarts with a job waiting', async () => {
    const conversationId = '00000000-0000-4000-8000-0000000000c2';
    const first = await startBackend({ queue: true });
    await first.get(ConversationsService).scheduleTurn(first.shop.shopId, conversationId);
    // The job is stored in the database; the first server stops before it runs (its shop stays for the check).
    await first.moduleRef.close();
    const second = await startBackend({ queue: true });
    try {
      await until(async () => {
        const rows = await second.database.db.selectFrom('domain_events').select('id').where('subject_id', '=', conversationId).execute();
        return rows.length === 1;
      });
    } finally {
      await second.database.db.deleteFrom('shops').where('id', '=', first.shop.shopId).execute();
      await second.stop();
    }
  });
});
