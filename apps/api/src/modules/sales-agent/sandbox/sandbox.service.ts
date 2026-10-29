import { BadRequestException, ConflictException, Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { DatabaseService } from '../../../database/database.service.js';
import type { ConversationMode, MessageKind } from '../../../database/types.js';
import { TranscribeHandler } from '../../transcription/transcribe.handler.js';
import { MediaStorageService } from '../../whatsapp/media-storage.service.js';
import { baseMimeType, extensionFor } from '../../whatsapp/media-types.js';
import { SalesAgentService, type SkipReason } from '../sales-agent.service.js';

/** A wa_id no real number can have (it starts with 0): the sandbox customer. */
const SANDBOX_WA_ID = '000000000000';

export interface SandboxResult {
  /** `replied`: the agent answered; `superseded`: dropped, the customer wrote again meanwhile; `skipped`: it did not answer. */
  status: 'replied' | 'superseded' | 'skipped';
  reason?: SkipReason;
  conversationId: string;
  mode: ConversationMode;
  /** What the AI wrote in this turn (text, photos, order summary), with « Pourquoi cette réponse ? ». */
  messages: { id: string; kind: MessageKind; body: string | null; why: string[]; payload: unknown; mediaPath: string | null }[];
  tools: { name: string; input: unknown; output: unknown }[];
  check: { result: 'passed' | 'retried' | 'blocked' | 'not_run'; failures: { rule: string; detail: string; phrase?: string }[] };
  cost: { dh: number; model: string | null; promptVersion: string | null; inputTokens: number; cachedInputTokens: number; outputTokens: number };
  escalation: { id: string; reason: string } | null;
  handoff: { id: string; kind: string } | null;
  order: { number: number; status: string; totalDh: number } | null;
}

/**
 * The sandbox: the seller talks to her own agent as if she were a customer, on a test conversation of her shop. The whole agent
 * runs (prompt, tools, check, journal) and nothing is sent to WhatsApp. The test customer, conversation and orders are marked
 * `is_sandbox`: they stay out of the lists, the figures and the costs of the shop.
 */
@Injectable()
export class SandboxService {
  constructor(
    private readonly database: DatabaseService,
    private readonly agent: SalesAgentService,
    private readonly transcribe: TranscribeHandler,
    private readonly storage: MediaStorageService,
  ) {}

  /** A message of the seller playing the customer; `replyId` when she taps a button or a row of a menu (its title is `text`). */
  async send(shopId: string, text: string, replyId?: string): Promise<SandboxResult> {
    const conversationId = await this.ensureConversation(shopId);
    const now = new Date();
    await this.database.transaction(async (tx) => {
      await tx.insertInto('messages').values({ shop_id: shopId, conversation_id: conversationId, kind: 'text', sender: 'customer', body: text, ...(replyId ? { payload: JSON.stringify({ reply: { id: replyId, title: text } }) } : {}) }).execute();
      await tx.updateTable('conversations').set({ last_customer_message_at: now, last_activity_at: now }).where('id', '=', conversationId).where('shop_id', '=', shopId).execute();
    });
    return this.turn(shopId, conversationId, now);
  }

  /** A voice note of the seller playing the customer: stored, transcribed like a real one, then answered. */
  async sendVoice(shopId: string, audio: Buffer, mimeType: string): Promise<SandboxResult> {
    const extension = baseMimeType(mimeType).startsWith('audio/') ? extensionFor(mimeType) : undefined;
    if (!extension) throw new BadRequestException(`audio type not accepted (${baseMimeType(mimeType)})`);
    if (!this.storage.configured) throw new ConflictException('the media storage is not configured on this server');
    const conversationId = await this.ensureConversation(shopId);
    const now = new Date();
    const id = randomUUID();
    const path = `${shopId}/${conversationId}/${id}.${extension}`;
    await this.storage.upload(path, audio, baseMimeType(mimeType));
    await this.database.transaction(async (tx) => {
      await tx.insertInto('messages').values({ id, shop_id: shopId, conversation_id: conversationId, kind: 'voice', sender: 'customer', media_path: path }).execute();
      await tx.updateTable('conversations').set({ last_customer_message_at: now, last_activity_at: now }).where('id', '=', conversationId).where('shop_id', '=', shopId).execute();
    });
    await this.transcribe.handle({ messageId: id });
    return this.turn(shopId, conversationId, now);
  }

  private async turn(shopId: string, conversationId: string, now: Date): Promise<SandboxResult> {
    const outcome = await this.agent.runTurn(shopId, conversationId, now);

    const conversation = await this.database.db.selectFrom('conversations').select(['mode', 'active_order_id']).where('id', '=', conversationId).executeTakeFirstOrThrow();
    const order = conversation.active_order_id
      ? await this.database.db.selectFrom('orders').select(['number', 'status', 'total_dh']).where('id', '=', conversation.active_order_id).executeTakeFirst()
      : undefined;
    const base = {
      conversationId,
      mode: conversation.mode,
      order: order ? { number: order.number, status: order.status, totalDh: Number(order.total_dh) } : null,
    };
    if (outcome.status === 'skipped') {
      return { ...base, status: 'skipped', reason: outcome.reason, messages: [], tools: [], check: { result: 'not_run', failures: [] }, cost: { dh: 0, model: null, promptVersion: null, inputTokens: 0, cachedInputTokens: 0, outputTokens: 0 }, escalation: null, handoff: null };
    }
    const { draft } = outcome;
    const messages = outcome.messageIds.length
      ? await this.database.db.selectFrom('messages').select(['id', 'kind', 'body', 'why', 'payload', 'media_path']).where('id', 'in', outcome.messageIds).orderBy('created_at').orderBy('seq').execute()
      : [];
    return {
      ...base,
      status: outcome.superseded ? 'superseded' : 'replied',
      messages: messages.map((m) => ({ id: m.id, kind: m.kind, body: m.body, why: m.why, payload: m.payload, mediaPath: m.media_path })),
      tools: draft.state.calls,
      check: { result: draft.check.result, failures: draft.check.failures },
      cost: { dh: draft.costDh, model: draft.model, promptVersion: draft.context.promptVersion, inputTokens: draft.usage.inputTokens, cachedInputTokens: draft.usage.cachedInputTokens, outputTokens: draft.usage.outputTokens },
      escalation: draft.state.escalation,
      handoff: draft.state.handoff,
    };
  }

  /** Erases the test conversation, its orders and its journal; the next message starts again from nothing. */
  async reset(shopId: string): Promise<void> {
    await this.database.transaction(async (tx) => {
      const customer = await tx.selectFrom('customers').select('id').where('shop_id', '=', shopId).where('is_sandbox', '=', true).executeTakeFirst();
      if (!customer) return;
      const conversation = await tx.selectFrom('conversations').select('id').where('shop_id', '=', shopId).where('customer_id', '=', customer.id).executeTakeFirst();
      if (conversation) {
        // The journal is append-only: its rows are deleted, never updated, so they go before the conversation they point at.
        await tx.deleteFrom('ai_runs').where('shop_id', '=', shopId).where('conversation_id', '=', conversation.id).execute();
        await tx.updateTable('conversations').set({ active_order_id: null }).where('id', '=', conversation.id).execute();
      }
      await tx.deleteFrom('orders').where('shop_id', '=', shopId).where('customer_id', '=', customer.id).execute();
      await tx.deleteFrom('customers').where('id', '=', customer.id).where('shop_id', '=', shopId).execute();
    });
  }

  private async ensureConversation(shopId: string): Promise<string> {
    return this.database.transaction(async (tx) => {
      let customer = await tx.selectFrom('customers').select('id').where('shop_id', '=', shopId).where('is_sandbox', '=', true).executeTakeFirst();
      if (!customer) {
        customer = await tx
          .insertInto('customers')
          .values({ shop_id: shopId, name: 'Cliente de test (bac à sable)', wa_id: SANDBOX_WA_ID, is_sandbox: true })
          .returning('id')
          .executeTakeFirstOrThrow();
      }
      const existing = await tx.selectFrom('conversations').select('id').where('shop_id', '=', shopId).where('customer_id', '=', customer.id).executeTakeFirst();
      if (existing) return existing.id;
      const created = await tx
        .insertInto('conversations')
        .values({ shop_id: shopId, customer_id: customer.id, is_sandbox: true })
        .returning('id')
        .executeTakeFirstOrThrow();
      return created.id;
    });
  }
}
