import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import type { Db } from '../../database/database.service.js';
import type { AgentActionState, AgentAutonomy, AgentKind } from '../../database/types.js';

export interface AgentActionInput {
  shopId: string;
  agent: AgentKind;
  actionType: string;
  targetType: string;
  targetId?: string;
  /** The reasons shown to the seller. */
  why?: string[];
  autonomy: AgentAutonomy;
  /** `proposal` waits for the seller; the two others are recorded as already executed. */
  undoableUntil?: Date;
}

/**
 * The log of what the agents did or proposed. No agent calls it yet (the supervisor comes later), but the rules are here:
 * proposed → executed or rejected; executed → undone, and only while the seller may still undo it.
 */
@Injectable()
export class AgentActionsService {
  async record(db: Db, input: AgentActionInput): Promise<string> {
    const executed = input.autonomy !== 'proposal';
    if (input.undoableUntil && !executed) throw new ConflictException('only an executed action can be undone');
    const row = await db
      .insertInto('agent_actions')
      .values({
        shop_id: input.shopId,
        agent: input.agent,
        action_type: input.actionType,
        target_type: input.targetType,
        target_id: input.targetId ?? null,
        why: input.why ?? [],
        autonomy: input.autonomy,
        state: executed ? 'executed' : 'proposed',
        undoable_until: input.undoableUntil ?? null,
      })
      .returning('id')
      .executeTakeFirstOrThrow();
    return row.id;
  }

  /** The seller approved a proposal (the caller has then done the work). */
  markExecuted(db: Db, shopId: string, id: string): Promise<void> {
    return this.move(db, shopId, id, 'proposed', 'executed');
  }

  markRejected(db: Db, shopId: string, id: string): Promise<void> {
    return this.move(db, shopId, id, 'proposed', 'rejected');
  }

  /** Undo is allowed only before `undoable_until` (an action without that date cannot be undone). */
  async markUndone(db: Db, shopId: string, id: string, now = new Date()): Promise<void> {
    const action = await this.find(db, shopId, id);
    if (action.state !== 'executed') throw new ConflictException(`an action ${action.state} cannot be undone`);
    if (!action.undoable_until || action.undoable_until.getTime() < now.getTime()) {
      throw new ConflictException('the time to undo this action has passed');
    }
    await this.move(db, shopId, id, 'executed', 'undone');
  }

  private async find(db: Db, shopId: string, id: string) {
    const action = await db.selectFrom('agent_actions').selectAll().where('id', '=', id).where('shop_id', '=', shopId).executeTakeFirst();
    if (!action) throw new NotFoundException('agent action not found');
    return action;
  }

  private async move(db: Db, shopId: string, id: string, from: AgentActionState, to: AgentActionState): Promise<void> {
    const result = await db
      .updateTable('agent_actions')
      .set({ state: to })
      .where('id', '=', id)
      .where('shop_id', '=', shopId)
      .where('state', '=', from)
      .executeTakeFirst();
    if (result.numUpdatedRows === 0n) {
      const action = await this.find(db, shopId, id);
      throw new ConflictException(`an action ${action.state} cannot become ${to}`);
    }
  }
}
