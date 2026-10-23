import { Injectable, NotFoundException } from '@nestjs/common';
import { DatabaseService, type Db } from '../../database/database.service.js';
import type { ConversationMode, HumanRequestKind, SystemEvent } from '../../database/types.js';
import { EventsService } from '../../events/events.service.js';

export interface EscalationInput {
  shopId: string;
  conversationId: string;
  /** `unknown`: the agent has no answer; `city`: the delivery city is not in the table; `blocked`: the pre-send check refused the reply twice. */
  reason: 'unknown' | 'city' | 'blocked';
  /** The customer's words, as written. */
  question: string;
  /** The question in plain French for the seller. */
  questionFr: string;
  /** French translation of the customer's words when they are not French. */
  questionTranslationFr?: string;
  cityName?: string;
  summary?: string;
  /** reason `blocked`: the reply that was refused, and why (a banned phrase, a wrong amount...). */
  blockedDraft?: string;
  blockedPhrase?: string;
}

export interface HumanRequestInput {
  shopId: string;
  conversationId: string;
  kind: HumanRequestKind;
  summary: string;
  /** What the agent already told the customer (it promises nothing). */
  aiSaid?: string;
}

/**
 * What the agent cannot settle itself: a question for the seller (« Questions de l'IA ») or a request only a human handles
 * (« À traiter par un humain »). Both stop the agent on the conversation until the seller acts.
 */
@Injectable()
export class EscalationsService {
  constructor(
    private readonly database: DatabaseService,
    private readonly events: EventsService,
  ) {}

  /** Asks the seller. The same open question is not asked twice. */
  async escalate(input: EscalationInput): Promise<{ id: string; created: boolean }> {
    const result = await this.database.transaction(async (tx) => {
      const conversation = await this.lockConversation(tx, input.shopId, input.conversationId);
      const open = await tx
        .selectFrom('escalations')
        .select('id')
        .where('shop_id', '=', input.shopId)
        .where('conversation_id', '=', input.conversationId)
        .where('status', '=', 'open')
        .where('reason', '=', input.reason)
        .where('question', '=', input.question)
        .executeTakeFirst();
      if (open) return { id: open.id, created: false };
      const row = await tx
        .insertInto('escalations')
        .values({
          shop_id: input.shopId,
          conversation_id: input.conversationId,
          from_sandbox: conversation.is_sandbox,
          reason: input.reason,
          question: input.question,
          question_translation_fr: input.questionTranslationFr ?? null,
          question_fr: input.questionFr,
          summary: input.summary ?? '',
          city_name: input.reason === 'city' ? (input.cityName ?? input.question.slice(0, 80)) : null,
          blocked_draft: input.reason === 'blocked' ? (input.blockedDraft ?? '') : null,
          blocked_phrase: input.reason === 'blocked' ? (input.blockedPhrase ?? 'contrôle') : null,
        })
        .returning('id')
        .executeTakeFirstOrThrow();
      if (input.reason === 'blocked') await this.stopAgent(tx, input.shopId, input.conversationId, 'waiting', 'reply_blocked', { word: input.blockedPhrase ?? 'contrôle', escalation_id: row.id });
      else await this.stopAgent(tx, input.shopId, input.conversationId, 'waiting', 'escalated', { reason: input.reason, escalation_id: row.id });
      await this.events.record(tx, { shopId: input.shopId, type: 'EscalationCreated', actor: 'sales_agent', subjectType: 'escalation', subjectId: row.id, payload: { reason: input.reason, conversationId: input.conversationId } });
      return { id: row.id, created: true };
    });
    if (result.created) await this.events.requestDelivery();
    return result;
  }

  /** Sends an exchange, a return or a complaint to the seller. The same open request is not created twice. */
  async routeToHuman(input: HumanRequestInput): Promise<{ id: string; created: boolean }> {
    const result = await this.database.transaction(async (tx) => {
      const conversation = await this.lockConversation(tx, input.shopId, input.conversationId);
      const open = await tx
        .selectFrom('human_requests')
        .select('id')
        .where('shop_id', '=', input.shopId)
        .where('conversation_id', '=', input.conversationId)
        .where('status', '=', 'open')
        .where('kind', '=', input.kind)
        .executeTakeFirst();
      if (open) return { id: open.id, created: false };
      const row = await tx
        .insertInto('human_requests')
        .values({ shop_id: input.shopId, conversation_id: input.conversationId, kind: input.kind, order_id: conversation.active_order_id, summary: input.summary, ai_said: input.aiSaid ?? '' })
        .returning('id')
        .executeTakeFirstOrThrow();
      await this.stopAgent(tx, input.shopId, input.conversationId, 'to_handle', 'routed_to_human', { request_kind: input.kind, request_id: row.id });
      await this.events.record(tx, { shopId: input.shopId, type: 'HumanRequestCreated', actor: 'sales_agent', subjectType: 'human_request', subjectId: row.id, payload: { kind: input.kind, conversationId: input.conversationId } });
      return { id: row.id, created: true };
    });
    if (result.created) await this.events.requestDelivery();
    return result;
  }

  private async lockConversation(tx: Db, shopId: string, conversationId: string) {
    const conversation = await tx
      .selectFrom('conversations')
      .select(['mode', 'is_sandbox', 'active_order_id'])
      .where('id', '=', conversationId)
      .where('shop_id', '=', shopId)
      .forUpdate()
      .executeTakeFirst();
    if (!conversation) throw new NotFoundException('conversation not found');
    return conversation;
  }

  /** Hands the conversation over (the agent stops answering) and says so in the conversation. A seller who took over keeps it. */
  private async stopAgent(tx: Db, shopId: string, conversationId: string, mode: ConversationMode, line: SystemEvent, payload: Record<string, unknown>): Promise<void> {
    await tx.updateTable('conversations').set({ mode }).where('id', '=', conversationId).where('shop_id', '=', shopId).where('mode', '=', 'ai').execute();
    await tx.insertInto('messages').values({ shop_id: shopId, conversation_id: conversationId, kind: 'system', sender: 'system', system_event: line, payload: JSON.stringify(payload) }).execute();
  }
}
