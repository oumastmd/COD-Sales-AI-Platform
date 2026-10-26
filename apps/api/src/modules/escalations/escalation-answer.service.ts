import { sql } from 'kysely';
import { ConflictException, Injectable, NotFoundException, UnprocessableEntityException } from '@nestjs/common';
import { DatabaseService } from '../../database/database.service.js';
import type { AnswerScope } from '../../database/types.js';
import { EventsService } from '../../events/events.service.js';
import { QueueService } from '../../queue/queue.service.js';
import { EMBED_KNOWLEDGE_QUEUE } from '../knowledge/embed-knowledge.handler.js';
import { SEND_MESSAGE_QUEUE } from '../outbound/outbound-message.service.js';
import { AnswerAdapterService } from './answer-adapter.service.js';
import { why } from '../sales-agent/explain.js';
import { RELAY_ANSWER_QUEUE } from './relay-answer.handler.js';

export interface CityToAdd {
  name: string;
  altNames: string[];
  feeDh: number;
  deliveryHours: number;
}

export interface AnswerCommand {
  shopId: string;
  escalationId: string;
  userId: string;
  /** What the seller wrote, in French. */
  text: string;
  scope: AnswerScope;
  cityToAdd?: CityToAdd;
}

export interface AnswerOutcome {
  messageId: string | null;
  learnedId: string | null;
  addedCity: string | null;
}

/**
 * The seller answers a question of the AI: the answer is reworded in the customer's language and sent, the question is closed,
 * and, if asked, the answer is remembered for all customers (« Ce que l'IA a appris ») and the unknown city joins the delivery
 * table. The conversation goes back to the AI. All of it is written in one transaction; the sending is queued after it.
 */
@Injectable()
export class EscalationAnswerService {
  constructor(
    private readonly database: DatabaseService,
    private readonly events: EventsService,
    private readonly jobs: QueueService,
    private readonly adapter: AnswerAdapterService,
  ) {}

  /** The shop of a question, to check access before acting on it. Null when it does not exist. */
  async shopOf(escalationId: string): Promise<string | null> {
    const row = await this.database.db.selectFrom('escalations').select('shop_id').where('id', '=', escalationId).executeTakeFirst();
    return row?.shop_id ?? null;
  }

  async answer(command: AnswerCommand): Promise<AnswerOutcome> {
    const { shopId, escalationId } = command;
    const escalation = await this.database.db.selectFrom('escalations').selectAll().where('id', '=', escalationId).where('shop_id', '=', shopId).executeTakeFirst();
    if (!escalation) throw new NotFoundException('question not found');
    if (escalation.status !== 'open') throw new ConflictException('this question was already answered');
    if (escalation.reason === 'city' && command.scope === 'general' && !command.cityToAdd) {
      // Remembering « we deliver to X » without X in the delivery table would teach the AI something the table contradicts.
      throw new UnprocessableEntityException('an unknown city must be added to the delivery table with its fee');
    }

    const conversation = escalation.conversation_id
      ? await this.database.db
          .selectFrom('conversations')
          .select(['id', 'language', 'customer_id', 'is_sandbox'])
          .where('id', '=', escalation.conversation_id)
          .where('shop_id', '=', shopId)
          .executeTakeFirst()
      : undefined;

    // What the customer receives: the AI's own wording when the seller picked one of its suggestions, otherwise a rewording.
    const suggestions = (escalation.suggestions ?? []) as { text: string; adapted: string }[];
    const suggested = suggestions.find((s) => s.text === command.text);
    // A real customer gets the rewording in the background (a model call takes seconds, the seller must not wait on a button): the
    // message is stored now with the seller's words, and sent once reworded. The sandbox reaches nobody and shows the rewording.
    const later = !!conversation && !conversation.is_sandbox && !suggested;
    const adapted = conversation
      ? (suggested?.adapted ??
        (later ? command.text : await this.adapter.adapt({ shopId, conversationId: conversation.id, sandbox: conversation.is_sandbox }, command.text, escalation.question, conversation.language)))
      : null;

    const outcome = await this.database.transaction(async (tx) => {
      const locked = await tx.selectFrom('escalations').select('status').where('id', '=', escalationId).where('shop_id', '=', shopId).forUpdate().executeTakeFirstOrThrow();
      if (locked.status !== 'open') throw new ConflictException('this question was already answered');
      await tx
        .updateTable('escalations')
        .set({ status: 'answered', answer_text: command.text, answer_scope: command.scope, answered_at: new Date(), answered_by: command.userId })
        .where('id', '=', escalationId)
        .execute();

      let messageId: string | null = null;
      if (conversation && adapted) {
        // Not a message of the conversation's own flow: it does not move the conversation up the list (last_activity_at stays).
        const message = await tx
          .insertInto('messages')
          .values({
            shop_id: shopId,
            conversation_id: conversation.id,
            kind: 'text',
            sender: 'ai',
            body: adapted,
            relayed: true,
            original_body: command.text,
            payload: JSON.stringify(later ? { relay_pending: true, question: escalation.question.slice(0, 1000) } : {}),
            why: [why('seller_relayed')],
          })
          .returning('id')
          .executeTakeFirstOrThrow();
        messageId = message.id;
        await tx.updateTable('conversations').set({ mode: 'ai' }).where('id', '=', conversation.id).where('shop_id', '=', shopId).where('mode', '=', 'waiting').execute();
      }

      let addedCity: string | null = null;
      if (command.cityToAdd) {
        const city = command.cityToAdd;
        const known = await tx.selectFrom('cities').select('id').where('shop_id', '=', shopId).where((eb) => eb(eb.fn('lower', ['name']), '=', city.name.trim().toLowerCase())).executeTakeFirst();
        if (!known) {
          await tx
            .insertInto('cities')
            .values({ shop_id: shopId, name: city.name.trim(), alt_names: city.altNames, fee_dh: String(city.feeDh), delivery_hours: city.deliveryHours, served: true, sort_order: sql<number>`(select coalesce(max(sort_order), 0) + 1 from public.cities where shop_id = ${shopId})` })
            .execute();
          addedCity = city.name.trim();
        }
      }

      let learnedId: string | null = null;
      if (command.scope === 'general') {
        const entry = await tx
          .insertInto('knowledge_entries')
          .values({
            shop_id: shopId,
            question: escalation.question_fr ?? escalation.question,
            answer: command.text,
            source_customer_id: conversation && !conversation.is_sandbox ? conversation.customer_id : null,
            source_escalation_id: escalationId,
          })
          .returning('id')
          .executeTakeFirstOrThrow();
        learnedId = entry.id;
      }

      await tx
        .insertInto('activity_events')
        .values({
          shop_id: shopId,
          kind: 'seller_answered',
          customer_id: conversation && !conversation.is_sandbox ? conversation.customer_id : null,
          conversation_id: escalation.conversation_id,
          escalation_id: escalationId,
          remembered: command.scope === 'general',
        })
        .execute();
      await this.events.record(tx, {
        shopId,
        type: 'EscalationAnswered',
        actor: 'seller',
        subjectType: 'escalation',
        subjectId: escalationId,
        payload: { scope: command.scope, conversationId: escalation.conversation_id, learnedId },
      });
      return { messageId, learnedId, addedCity };
    });

    if (outcome.messageId && conversation && !conversation.is_sandbox) {
      if (later) await this.jobs.enqueue(RELAY_ANSWER_QUEUE, { messageId: outcome.messageId }, { singletonKey: outcome.messageId });
      else await this.jobs.enqueue(SEND_MESSAGE_QUEUE, { messageId: outcome.messageId });
    }
    if (outcome.learnedId) await this.jobs.enqueue(EMBED_KNOWLEDGE_QUEUE);
    await this.events.requestDelivery();
    return outcome;
  }

  /** « À traiter par un humain » done: the request closes and the AI takes the conversation back. Already handled is fine. */
  async markHandled(shopId: string, requestId: string, userId: string): Promise<void> {
    await this.database.transaction(async (tx) => {
      const request = await tx.selectFrom('human_requests').select(['status', 'conversation_id']).where('id', '=', requestId).where('shop_id', '=', shopId).forUpdate().executeTakeFirst();
      if (!request) throw new NotFoundException('request not found');
      if (request.status === 'handled') return;
      await tx.updateTable('human_requests').set({ status: 'handled', handled_at: new Date(), handled_by: userId }).where('id', '=', requestId).execute();
      await tx.updateTable('conversations').set({ mode: 'ai' }).where('id', '=', request.conversation_id).where('shop_id', '=', shopId).where('mode', '=', 'to_handle').execute();
      await this.events.record(tx, { shopId, type: 'HumanRequestHandled', actor: 'seller', subjectType: 'human_request', subjectId: requestId, payload: { conversationId: request.conversation_id } });
    });
    await this.events.requestDelivery();
  }

  /** The shop of a human request, to check access before acting on it. Null when it does not exist. */
  async shopOfRequest(requestId: string): Promise<string | null> {
    const row = await this.database.db.selectFrom('human_requests').select('shop_id').where('id', '=', requestId).executeTakeFirst();
    return row?.shop_id ?? null;
  }
}
