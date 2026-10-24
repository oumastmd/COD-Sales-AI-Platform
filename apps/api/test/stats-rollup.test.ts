import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { Kysely } from 'kysely';
import type { DB } from '../src/database/types.js';
import { createApp } from '../src/app.js';
import { useTestEnv } from './support/env.js';
import { createShop } from './support/fixtures.js';
import { DatabaseService } from '../src/database/database.service.js';
import { RefreshStatsHandler } from '../src/modules/stats/refresh-stats.handler.js';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';

describe('the roll-up of the figures and of the feed', () => {
  let app: NestFastifyApplication;
  let db: Kysely<DB>;
  let shop: Awaited<ReturnType<typeof createShop>>;
  let handler: RefreshStatsHandler;

  beforeAll(async () => {
    useTestEnv();
    app = await createApp();
    await app.init();
    db = app.get(DatabaseService).db;
    handler = app.get(RefreshStatsHandler);
    shop = await createShop(db);
  }, 60_000);
  afterAll(async () => {
    await shop.cleanup();
    await app.close();
  });

  it('counts the conversation and the questions, writes each line of the feed once, and gives the same figures when run again', async () => {
    const conversation = await db.insertInto('conversations').values({ shop_id: shop.shopId, customer_id: shop.customerId }).returning('id').executeTakeFirstOrThrow();
    await db.insertInto('messages').values({ shop_id: shop.shopId, conversation_id: conversation.id, kind: 'text', sender: 'customer', body: 'Salam' }).execute();
    await db.insertInto('messages').values({ shop_id: shop.shopId, conversation_id: conversation.id, kind: 'text', sender: 'ai', body: 'Salam !' }).execute();
    await db
      .insertInto('escalations')
      .values({ shop_id: shop.shopId, conversation_id: conversation.id, reason: 'blocked', question: 'q', question_fr: 'q', blocked_phrase: 'or massif' })
      .execute();

    await handler.refreshAll();
    await handler.refreshAll();

    const metrics = Object.fromEntries((await db.selectFrom('shop_metrics').selectAll().where('shop_id', '=', shop.shopId).execute()).map((m) => [m.metric, m]));
    expect(Number(metrics.ai_handled_percent?.value)).toBe(100);
    expect(Number(metrics.questions_asked_before?.value)).toBe(1);
    expect(metrics.blocked_top_word_count?.label).toBe('or massif');
    const day = await db.selectFrom('daily_stats').selectAll().where('shop_id', '=', shop.shopId).executeTakeFirstOrThrow();
    expect(day.conversations).toBe(1);
    const feed = await db.selectFrom('activity_events').select(['kind', 'word']).where('shop_id', '=', shop.shopId).execute();
    expect(feed).toEqual([{ kind: 'reply_blocked', word: 'or massif' }]);
  });
});
