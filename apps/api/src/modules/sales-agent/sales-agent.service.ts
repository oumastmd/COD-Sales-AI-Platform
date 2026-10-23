import { Inject, Injectable, Logger } from '@nestjs/common';
import { isStepCount } from 'ai';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';
import { DatabaseService } from '../../database/database.service.js';
import { EventsService } from '../../events/events.service.js';
import { BudgetExceededError, type AiUsage } from '../ai/ai-pricing.js';
import { AiRunsService } from '../ai/ai-runs.service.js';
import { AiService } from '../ai/ai.service.js';
import { EscalationsService } from '../escalations/escalations.service.js';
import { localClock } from './context/clock.js';
import { SalesContextService, type SalesContext } from './context/sales-context.service.js';
import { SalesToolsFactory } from './tools/sales-tools.factory.js';
import { TurnState } from './tools/turn-state.js';

export type SkipReason =
  | 'no_conversation'
  | 'ai_paused'
  /** The seller took over, or the conversation waits for her answer or is hers to handle. */
  | 'not_ai_mode'
  | 'nothing_to_answer'
  | 'turn_in_progress'
  | 'budget_exceeded';

export interface TurnDraft {
  text: string;
  state: TurnState;
  context: SalesContext;
  model: string;
  usage: AiUsage;
  costDh: number;
  durationMs: number;
  sandbox: boolean;
}

export type TurnOutcome = { status: 'skipped'; reason: SkipReason } | { status: 'drafted'; draft: TurnDraft };

/** A claim on a conversation older than this was left by a crash. */
const CLAIM_EXPIRES_MINUTES = 5;
const MAX_OUTPUT_TOKENS = 500;

/**
 * One turn of the sales agent: the customer stopped writing, the agent reads the conversation, uses its tools, and writes
 * ONE reply for the whole burst. It does not send anything by itself: its reply is a draft that the pre-send check and the
 * sending step take over.
 */
@Injectable()
export class SalesAgentService {
  private readonly logger = new Logger(SalesAgentService.name);

  constructor(
    @Inject(ENV) private readonly env: Env,
    private readonly database: DatabaseService,
    private readonly context: SalesContextService,
    private readonly tools: SalesToolsFactory,
    private readonly ai: AiService,
    private readonly runs: AiRunsService,
    private readonly events: EventsService,
    private readonly escalations: EscalationsService,
  ) {}

  async runTurn(shopId: string, conversationId: string, now = new Date()): Promise<TurnOutcome> {
    const guard = await this.guards(shopId, conversationId);
    if (guard) return { status: 'skipped', reason: guard };
    if (!(await this.claim(shopId, conversationId))) return { status: 'skipped', reason: 'turn_in_progress' };
    try {
      return await this.turn(shopId, conversationId, now);
    } finally {
      await this.release(shopId, conversationId);
    }
  }

  /** Why the agent must not answer now, if it must not. */
  private async guards(shopId: string, conversationId: string): Promise<SkipReason | null> {
    const row = await this.database.db
      .selectFrom('conversations')
      .innerJoin('shop_settings', 'shop_settings.shop_id', 'conversations.shop_id')
      .select(['conversations.mode', 'shop_settings.ai_paused'])
      .where('conversations.id', '=', conversationId)
      .where('conversations.shop_id', '=', shopId)
      .executeTakeFirst();
    if (!row) return 'no_conversation';
    if (row.ai_paused) return 'ai_paused';
    if (row.mode !== 'ai') return 'not_ai_mode';
    return null;
  }

  private async turn(shopId: string, conversationId: string, now: Date): Promise<TurnOutcome> {
    const timeZone = (await this.database.db.selectFrom('shops').select('timezone').where('id', '=', shopId).executeTakeFirstOrThrow()).timezone;
    const today = localClock(now, timeZone).date;
    const context = await this.context.build(this.database.db, shopId, conversationId, { now });
    // Replayed turn, or the seller answered first: the last word is not the customer's.
    if (!context.awaitingReply) return { status: 'skipped', reason: 'nothing_to_answer' };

    const state = new TurnState(shopId, conversationId, context, today);
    const sandbox = context.conversation.sandbox;
    try {
      const call = await this.ai.generateText(
        { shopId, conversationId, sandbox },
        {
          system: context.system,
          messages: context.messages,
          tools: this.tools.forTurn(state),
          stopWhen: isStepCount(this.env.AI_MAX_STEPS),
          maxOutputTokens: MAX_OUTPUT_TOKENS,
          temperature: 0.3,
        },
      );
      const draft: TurnDraft = { text: call.value.text.trim(), state, context, model: call.model, usage: call.usage, costDh: call.costDh, durationMs: call.durationMs, sandbox };
      await this.record(shopId, conversationId, draft);
      return { status: 'drafted', draft };
    } catch (error) {
      if (!(error instanceof BudgetExceededError)) throw error;
      await this.stopForBudget(shopId, conversationId, context);
      return { status: 'skipped', reason: 'budget_exceeded' };
    }
  }

  /** Journal and event of the draft (the check and the sending come after and add to this). */
  private async record(shopId: string, conversationId: string, draft: TurnDraft): Promise<void> {
    await this.runs.record({
      shopId,
      conversationId,
      purpose: 'agent',
      model: draft.model,
      promptVersion: draft.context.promptVersion,
      sandbox: draft.sandbox,
      usage: draft.usage,
      costDh: draft.costDh,
      tools: draft.state.calls,
      durationMs: draft.durationMs,
    });
    await this.database.transaction((tx) =>
      this.events.record(tx, { shopId, type: 'AgentReplyDrafted', actor: 'sales_agent', subjectType: 'conversation', subjectId: conversationId, payload: { tools: draft.state.calls.map((c) => c.name), length: draft.text.length } }),
    );
    await this.events.requestDelivery();
  }

  /** Budget used up: the agent stops and the seller is asked to answer. The question is asked once, not at every message. */
  private async stopForBudget(shopId: string, conversationId: string, context: SalesContext): Promise<void> {
    const last = [...context.messages].reverse().find((m) => m.role === 'user');
    const words = typeof last?.content === 'string' ? last.content.slice(0, 1000) : '[message]';
    await this.escalations.escalate({
      shopId,
      conversationId,
      reason: 'unknown',
      question: words,
      questionFr: "Le budget IA du mois est épuisé : l'IA ne répond plus. Merci de répondre à cette cliente.",
    });
    await this.database.transaction((tx) =>
      this.events.record(tx, { shopId, type: 'AgentReplyBlocked', actor: 'sales_agent', subjectType: 'conversation', subjectId: conversationId, payload: { reason: 'budget_exceeded' } }),
    );
    await this.events.requestDelivery();
    this.logger.warn({ shopId, conversationId }, 'monthly budget used up: the agent no longer answers');
  }

  private async claim(shopId: string, conversationId: string): Promise<boolean> {
    const claimed = await this.database.db
      .updateTable('conversations')
      .set({ agent_turn_claimed_at: new Date() })
      .where('id', '=', conversationId)
      .where('shop_id', '=', shopId)
      .where((eb) => eb.or([eb('agent_turn_claimed_at', 'is', null), eb('agent_turn_claimed_at', '<', new Date(Date.now() - CLAIM_EXPIRES_MINUTES * 60_000))]))
      .executeTakeFirst();
    return Number(claimed.numUpdatedRows) > 0;
  }

  private async release(shopId: string, conversationId: string): Promise<void> {
    await this.database.db.updateTable('conversations').set({ agent_turn_claimed_at: null }).where('id', '=', conversationId).where('shop_id', '=', shopId).execute();
  }
}
