import { Injectable, Logger } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { DatabaseService } from '../../database/database.service.js';
import { EventsService } from '../../events/events.service.js';
import { QueueService } from '../../queue/queue.service.js';
import { AiRunsService } from '../ai/ai-runs.service.js';
import { SEND_MESSAGE_QUEUE } from '../outbound/outbound-message.service.js';
import { MediaStorageService } from '../whatsapp/media-storage.service.js';
import { conversationLanguageOf } from '../../text/language.js';
import { KnowledgeService } from '../knowledge/knowledge.service.js';
import { why as whyCode, whyLines } from './explain.js';
import type { TurnDraft } from './sales-agent.service.js';
import { SummarizeConversationHandler } from './summarize-conversation.handler.js';
import { confirmChoices } from './menus/menus.js';

const EXTENSION: Record<string, string> = { jpg: 'jpg', jpeg: 'jpg', png: 'png', webp: 'webp', mp4: 'mp4' };
const extensionOf = (path: string, fallback: string): string => EXTENSION[path.split('.').pop()?.toLowerCase() ?? ''] ?? fallback;

export interface Delivery {
  messageIds: string[];
  /** The customer wrote again while the reply was being written: it was dropped, the next turn answers everything. */
  superseded: boolean;
}

/**
 * Puts a checked reply in the conversation and sends it. The messages (photos, text, order summary), the journal line of the
 * run (pointing at the message) and the events are written in ONE transaction; the sending is queued after the commit, so a
 * crash leaves either everything or nothing, and a replayed turn finds the customer already answered.
 */
@Injectable()
export class AgentDeliveryService {
  private readonly logger = new Logger(AgentDeliveryService.name);

  constructor(
    private readonly database: DatabaseService,
    private readonly runs: AiRunsService,
    private readonly events: EventsService,
    private readonly jobs: QueueService,
    private readonly storage: MediaStorageService,
    private readonly summaries: SummarizeConversationHandler,
    private readonly knowledge: KnowledgeService,
  ) {}

  async deliver(draft: TurnDraft): Promise<Delivery> {
    const { shopId, conversationId } = draft.state;
    const blocked = draft.check.result === 'blocked';

    // The jewel's files are copied next to the conversation's other media (where the app reads them), before the transaction:
    // an orphan copy after a failure is harmless, a message pointing at a missing file is not.
    const wanted = blocked
      ? []
      : draft.state.media.map((media) => {
          const id = randomUUID();
          return { ...media, id, path: `${shopId}/${conversationId}/${id}.${extensionOf(media.path, media.kind === 'photo' ? 'jpg' : 'mp4')}`, from: media.path };
        });
    // A file missing from the storage must not lose the whole reply (validation 25/10/2026: the turn crashed and the customer got
    // nothing): the text goes out without that photo or video.
    const files: typeof wanted = [];
    for (const file of wanted) {
      if (!this.storage.configured) {
        files.push(file);
        continue;
      }
      try {
        await this.storage.copyProductMedia(file.from, file.path);
        files.push(file);
      } catch (error) {
        this.logger.warn(`media ${file.from} skipped: ${error instanceof Error ? error.message : String(error)}`);
      }
    }

    const result = await this.database.transaction(async (tx) => {
      const conversation = await tx.selectFrom('conversations').select('id').where('id', '=', conversationId).where('shop_id', '=', shopId).forUpdate().executeTakeFirstOrThrow();
      const newer = draft.context.lastCustomerSeq
        ? await tx
            .selectFrom('messages')
            .select('id')
            .where('conversation_id', '=', conversation.id)
            .where('shop_id', '=', shopId)
            .where('sender', '=', 'customer')
            .where('seq', '>', draft.context.lastCustomerSeq)
            .limit(1)
            .executeTakeFirst()
        : undefined;

      const run = { shopId, conversationId, purpose: 'agent' as const, model: draft.model, promptVersion: draft.context.promptVersion, sandbox: draft.sandbox, usage: draft.usage, costDh: draft.costDh, tools: draft.state.calls, durationMs: draft.durationMs };
      const detail = { ...(draft.check.failures.length > 0 ? { failures: draft.check.failures } : {}), ...(draft.blockedText ? { blockedDraft: draft.blockedText } : {}) };

      if (newer) {
        const recorded = await this.runs.recordIn(tx, { ...run, checkResult: draft.check.result, checkDetail: { ...detail, superseded: true } });
        await this.events.record(tx, { shopId, type: 'AgentReplyBlocked', actor: 'sales_agent', subjectType: 'conversation', subjectId: conversationId, payload: { reason: 'superseded' } });
        return { messageIds: [] as string[], alerted: recorded.alerted, superseded: true };
      }

      const why = whyLines(draft);
      const messageIds: string[] = [];
      const insert = async (values: Record<string, unknown>): Promise<string> => {
        const row = await tx
          .insertInto('messages')
          .values({ shop_id: shopId, conversation_id: conversationId, sender: 'ai', ...values } as never)
          .returning('id')
          .executeTakeFirstOrThrow();
        messageIds.push(row.id);
        return row.id;
      };
      for (const file of files) await insert({ id: file.id, kind: file.kind === 'photo' ? 'image' : 'video', product_id: file.productId, variant_id: file.variantId, media_path: this.storage.configured ? file.path : file.from, why: [] });
      const textId = draft.text ? await insert({ kind: 'text', body: draft.text, why }) : null;
      if (!blocked && draft.state.recap) {
        const recap = draft.context.quickReplies ? { ...draft.state.recap, choices: confirmChoices() } : draft.state.recap;
        await insert({ kind: 'recap', payload: JSON.stringify(recap), why: [whyCode('recap_server'), whyCode('amounts_verified')] });
      }
      if (!blocked && draft.state.menu && draft.context.quickReplies) {
        await insert({ kind: 'choices', body: draft.state.menu.body, payload: JSON.stringify({ choices: draft.state.menu.choices }), why: [whyCode('menu_server')] });
      }

      const language = conversationLanguageOf(draft.context.languageTexts);
      await tx
        .updateTable('conversations')
        .set({ last_activity_at: new Date(), ...(language ? { language } : {}) })
        .where('id', '=', conversationId)
        .where('shop_id', '=', shopId)
        .execute();
      if (!blocked) await this.knowledge.markUsed(tx, shopId, draft.context.learnedAnswers.map((a) => a.id));
      const recorded = await this.runs.recordIn(tx, { ...run, messageId: textId ?? messageIds[0] ?? null, checkResult: draft.check.result, checkDetail: Object.keys(detail).length > 0 ? detail : undefined });
      if (!blocked) {
        await this.events.record(tx, { shopId, type: 'AgentReplySent', actor: 'sales_agent', subjectType: 'conversation', subjectId: conversationId, payload: { messageIds, tools: draft.state.calls.map((c) => c.name), sandbox: draft.sandbox } });
      }
      return { messageIds, alerted: recorded.alerted, superseded: false };
    });

    if (!result.superseded && result.messageIds.length > 0 && !draft.sandbox) await this.jobs.enqueue(SEND_MESSAGE_QUEUE, { messageIds: result.messageIds });
    await this.events.requestDelivery();
    if (!result.superseded && !draft.sandbox) await this.summaries.request(shopId, conversationId);
    return { messageIds: result.messageIds, superseded: result.superseded };
  }
}
