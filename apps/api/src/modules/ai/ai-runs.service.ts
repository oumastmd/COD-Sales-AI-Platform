import { Injectable } from '@nestjs/common';
import { DatabaseService, type Db } from '../../database/database.service.js';
import { EventsService } from '../../events/events.service.js';
import { CostsService } from '../costs/costs.service.js';
import type { AiUsage } from './ai-pricing.js';
import { BudgetService } from './budget.service.js';

export interface AiToolCall {
  name: string;
  input: unknown;
  output: unknown;
}

export interface AiRunInput {
  shopId: string;
  conversationId?: string | null;
  /** The message the run produced, when one was sent. */
  messageId?: string | null;
  purpose: 'agent' | 'transcription' | 'embedding' | 'translation' | 'summary' | 'supervisor';
  model: string;
  promptVersion?: string;
  sandbox?: boolean;
  usage: AiUsage;
  costDh: number;
  tools?: AiToolCall[];
  checkResult?: 'passed' | 'retried' | 'blocked' | 'not_run';
  checkDetail?: Record<string, unknown>;
  durationMs?: number;
}

/**
 * The journal of the AI. A run is written once, when it is finished (the table is append-only): its cost is added to the
 * conversation and to the day in the same transaction, and the budget alert is raised if the month just crossed a threshold.
 */
@Injectable()
export class AiRunsService {
  constructor(
    private readonly database: DatabaseService,
    private readonly costs: CostsService,
    private readonly budget: BudgetService,
    private readonly events: EventsService,
  ) {}

  async record(run: AiRunInput): Promise<string> {
    const { id, alerted } = await this.database.transaction((tx) => this.recordIn(tx, run));
    if (alerted) await this.events.requestDelivery();
    return id;
  }

  /**
   * The same inside a transaction of the caller (a reply and its run are written together, the run pointing at the message).
   * `alerted` tells the caller to call `events.requestDelivery()` after the commit.
   */
  async recordIn(tx: Db, run: AiRunInput): Promise<{ id: string; alerted: boolean }> {
    const now = new Date();
    const row = await tx
      .insertInto('ai_runs')
      .values({
        shop_id: run.shopId,
        conversation_id: run.conversationId ?? null,
        message_id: run.messageId ?? null,
        purpose: run.purpose,
        model: run.model,
        prompt_version: run.promptVersion ?? null,
        sandbox: run.sandbox ?? false,
        input_tokens: run.usage.inputTokens,
        cached_input_tokens: run.usage.cachedInputTokens,
        output_tokens: run.usage.outputTokens,
        cost_dh: run.costDh.toFixed(5),
        tools: JSON.stringify(run.tools ?? []),
        check_result: run.checkResult ?? 'not_run',
        check_detail: run.checkDetail ? JSON.stringify(run.checkDetail) : null,
        duration_ms: run.durationMs === undefined ? null : Math.round(run.durationMs),
      })
      .returning('id')
      .executeTakeFirstOrThrow();
    let alerted = false;
    if (!run.sandbox) {
      if (run.conversationId) await this.costs.rollUp(tx, run.shopId, run.conversationId, now);
      await this.costs.rollUpAiCost(tx, run.shopId, now);
      alerted = await this.budget.notify(tx, run.shopId, await this.budget.status(tx, run.shopId, now));
    }
    return { id: row.id, alerted };
  }
}
