import { ConflictException, NotFoundException } from '@nestjs/common';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { EventsService } from '../src/events/events.service.js';
import { AgentActionsService } from '../src/modules/agents/agent-actions.service.js';
import { CatalogService } from '../src/modules/catalog/catalog.service.js';
import { startBackend } from './support/app.js';

describe('stock, outbox and agent actions (local database)', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let variantId: string;

  beforeAll(async () => {
    backend = await startBackend();
    const { db } = backend.database;
    const product = await db
      .insertInto('products')
      .values({ shop_id: backend.shop.shopId, name: 'Bague test', category: 'ring', price_dh: '100', sort_order: 1 })
      .returning('id')
      .executeTakeFirstOrThrow();
    const variant = await db
      .insertInto('variants')
      .values({ shop_id: backend.shop.shopId, product_id: product.id, metal: 'gold', size_label: '52', stock: 5 })
      .returning('id')
      .executeTakeFirstOrThrow();
    variantId = variant.id;
  });
  afterAll(() => backend.stop());

  const shopId = () => backend.shop.shopId;

  it('moves the stock by a relative amount, never below 0', async () => {
    const catalog = backend.get(CatalogService);
    const { db } = backend.database;
    expect(await catalog.adjustStock(db, shopId(), variantId, -2)).toBe(3);
    expect(await catalog.adjustStock(db, shopId(), variantId, 4)).toBe(7);
    expect(await catalog.adjustStock(db, shopId(), variantId, -50)).toBe(0);
    await expect(catalog.adjustStock(db, '00000000-0000-4000-8000-0000000000aa', variantId, 1)).rejects.toBeInstanceOf(NotFoundException);
  });

  it('keeps an event only if its transaction commits', async () => {
    const events = backend.get(EventsService);
    const subjectId = '00000000-0000-4000-8000-0000000000bb';
    const input = { shopId: shopId(), type: 'Test', actor: 'system' as const, subjectType: 'order', subjectId };
    await backend.database.transaction((tx) => events.record(tx, input));
    await backend.database.transaction(async (tx) => {
      await events.record(tx, input);
      throw new Error('rollback');
    }).catch(() => undefined);
    const rows = await backend.database.db.selectFrom('domain_events').select('delivered_at').where('subject_id', '=', subjectId).execute();
    expect(rows).toEqual([{ delivered_at: null }]);
  });

  describe('agent actions', () => {
    const base = { agent: 'supervisor' as const, actionType: 'validate_order', targetType: 'order' };

    it('records an automatic action as executed and a proposal as proposed', async () => {
      const actions = backend.get(AgentActionsService);
      const { db } = backend.database;
      const automatic = await actions.record(db, { ...base, shopId: shopId(), autonomy: 'automatic', why: ['Cliente fidèle'] });
      const proposal = await actions.record(db, { ...base, shopId: shopId(), autonomy: 'proposal' });
      const rows = await db.selectFrom('agent_actions').select(['id', 'state', 'why']).where('id', 'in', [automatic, proposal]).execute();
      expect(rows.find((r) => r.id === automatic)).toMatchObject({ state: 'executed', why: ['Cliente fidèle'] });
      expect(rows.find((r) => r.id === proposal)?.state).toBe('proposed');
    });

    it('approves or rejects a proposal once', async () => {
      const actions = backend.get(AgentActionsService);
      const { db } = backend.database;
      const approved = await actions.record(db, { ...base, shopId: shopId(), autonomy: 'proposal' });
      await actions.markExecuted(db, shopId(), approved);
      await expect(actions.markRejected(db, shopId(), approved)).rejects.toBeInstanceOf(ConflictException);
      const rejected = await actions.record(db, { ...base, shopId: shopId(), autonomy: 'proposal' });
      await actions.markRejected(db, shopId(), rejected);
      await expect(actions.markExecuted(db, shopId(), rejected)).rejects.toBeInstanceOf(ConflictException);
    });

    it('undoes an action only before its deadline', async () => {
      const actions = backend.get(AgentActionsService);
      const { db } = backend.database;
      const soon = await actions.record(db, { ...base, shopId: shopId(), autonomy: 'automatic_notify', undoableUntil: new Date(Date.now() + 60_000) });
      await actions.markUndone(db, shopId(), soon);
      const state = await db.selectFrom('agent_actions').select('state').where('id', '=', soon).executeTakeFirstOrThrow();
      expect(state.state).toBe('undone');

      const late = await actions.record(db, { ...base, shopId: shopId(), autonomy: 'automatic_notify', undoableUntil: new Date(Date.now() + 60_000) });
      await expect(actions.markUndone(db, shopId(), late, new Date(Date.now() + 120_000))).rejects.toBeInstanceOf(ConflictException);

      const noDeadline = await actions.record(db, { ...base, shopId: shopId(), autonomy: 'automatic' });
      await expect(actions.markUndone(db, shopId(), noDeadline)).rejects.toBeInstanceOf(ConflictException);
    });

    it('never touches the action of another shop', async () => {
      const actions = backend.get(AgentActionsService);
      const { db } = backend.database;
      const id = await actions.record(db, { ...base, shopId: shopId(), autonomy: 'proposal' });
      await expect(actions.markExecuted(db, '00000000-0000-4000-8000-0000000000aa', id)).rejects.toBeInstanceOf(NotFoundException);
    });
  });
});
