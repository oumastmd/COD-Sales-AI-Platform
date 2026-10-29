import { Inject, Injectable, Logger } from '@nestjs/common';
import { isStepCount } from 'ai';
import { sql } from 'kysely';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';
import { DatabaseService } from '../../database/database.service.js';
import { EventsService } from '../../events/events.service.js';
import { replyLanguageFor } from '../../text/language.js';
import type { ModelMessage } from 'ai';
import { addUsage, BudgetExceededError, type AiUsage } from '../ai/ai-pricing.js';
import { AiService } from '../ai/ai.service.js';
import { EscalationsService } from '../escalations/escalations.service.js';
import { localClock } from './context/clock.js';
import { AgentDeliveryService } from './agent-delivery.service.js';
import { KnowledgeService } from '../knowledge/knowledge.service.js';
import { allowedAmounts } from './checks/amounts.js';
import { preSendCheck, type CheckFailure, type CheckRule } from './checks/pre-send-check.js';
import { CONFIRM_QUESTION, orderThanksPhrase, recapLeadPhrase, waitingMessage } from './checks/waiting-message.js';
import { SalesContextService, type SalesContext } from './context/sales-context.service.js';
import { OrderDraftService } from '../orders/order-draft.service.js';
import { SalesToolsFactory } from './tools/sales-tools.factory.js';
import { plainWords } from './tools/tool-kit.js';
import { TurnState } from './tools/turn-state.js';
import { buildMenu, isBrowseChoice } from './menus/menu-builder.js';
import { CHOICE, mainMenu } from './menus/menus.js';
import { queueMenu } from './menus/queue-menu.js';

export type SkipReason =
  | 'no_conversation'
  | 'ai_paused'
  /** The seller took over, or the conversation waits for her answer or is hers to handle. */
  | 'not_ai_mode'
  | 'nothing_to_answer'
  | 'turn_in_progress'
  /** A voice note of the burst is still being transcribed: the turn comes back shortly. */
  | 'waiting_transcription'
  | 'budget_exceeded';

export interface TurnDraft {
  /** What the customer gets: the model's reply, or the waiting message when the check refused the reply twice. */
  text: string;
  check: { result: 'passed' | 'retried' | 'blocked'; failures: CheckFailure[] };
  /** The refused reply, when the check blocked it. */
  blockedText?: string;
  state: TurnState;
  context: SalesContext;
  model: string;
  usage: AiUsage;
  costDh: number;
  durationMs: number;
  sandbox: boolean;
}

export type TurnOutcome = { status: 'skipped'; reason: SkipReason } | { status: 'replied'; draft: TurnDraft; messageIds: string[]; superseded: boolean };

/** A claim on a conversation older than this was left by a crash. */
const CLAIM_EXPIRES_MINUTES = 5;
const MAX_OUTPUT_TOKENS = 500;
/** Words that always mean a human must handle it (French, darija in Latin and Arabic letters). */
const HANDOFF_WORDS: [kind: 'return' | 'exchange' | 'complaint', pattern: RegExp][] = [
  ['return', /rembours|retourn|renvoy|nrje3|nrja3|rje3 (lflous|l7sab)|ارجاع|إرجاع|استرجاع|استرداد/i],
  ['exchange', /[ée]chang|nbeddel|nbdl|tbdil|n7ewel|تبديل|نبدل|تغيير/i],
  ['complaint', /cass[ée]|ab[iî]m[ée]|ab[iî]me|d[ée][cç]u|r[ée]clam|mkassr|mkser|machi mzyan|kharba|مكسور|خاسر|تالف|شكاية/i],
];
/** A Moroccan mobile number (06/07, +212), written without spaces. */
const MOROCCAN_MOBILE = /(?:\+?212|0)[67]\d{8}/;

/** A message that starts with a greeting (Latin letters, Arabic letters, French): the answer may greet back. */
const GREETING_FROM_CUSTOMER = /^(salam|slm|salamo|assalam|bonjour|bonsoir|hello|hi\b|hey|السلام|سلام|مرحبا|أهلا|اهلا|صباح|مساء)/i;

/** A reply that promises to check (French, darija in Latin or Arabic letters, English). */
const SAYS_CHECKING =
  /v[ée]rifie|je regarde|je reviens|reviens vers vous|un instant|nt?2?ekked|ntekked|nt2ekd|nverifi|kanchik|kan?chik|nchik|nchouf|n9elleb|ngelleb|nt7a9a9|nta7a9a9|n3awd lik|nrje3 lik|nreje3|rje3 lik|ghadi nrje3|check|سأتأكد|سأتحقق|سأراجع|أعود إليك|سأعود|سأرجع إليك|سأسأل|لحظة|غانتأكد|غنرجع|نتأكد|كنشيك|نشيك|غنشيك|نتحقق|كنتحقق|غانتحقق|غادي نتحقق|نقلب|كنقلب|غنشوف|غانشوف|نرجع ليك|كنرجع|نرد عليك|نرجع إليك/i;
/** How long a turn waits for a voice note to be transcribed. */
const VOICE_WAIT_SECONDS = 90;

/**
 * One turn of the sales agent: the customer stopped writing, the agent reads the conversation, uses its tools, and writes
 * ONE reply for the whole burst. It does not send anything by itself: its reply is a draft that the pre-send check and the
 * sending step take over.
 */
/** What the seller reads where a banned phrase would be, when the reply was refused for another reason. */
const RULE_LABEL: Record<CheckRule, string> = {
  banned_phrase: 'phrase interdite',
  amount: 'montant incorrect',
  script: 'écriture en lettres latines',
  address: "forme d'adresse interdite",
  form: 'forme de la réponse',
};

@Injectable()
export class SalesAgentService {
  private readonly logger = new Logger(SalesAgentService.name);

  constructor(
    @Inject(ENV) private readonly env: Env,
    private readonly database: DatabaseService,
    private readonly context: SalesContextService,
    private readonly tools: SalesToolsFactory,
    private readonly ai: AiService,
    private readonly delivery: AgentDeliveryService,
    private readonly events: EventsService,
    private readonly escalations: EscalationsService,
    private readonly knowledge: KnowledgeService,
    private readonly orders: OrderDraftService,
  ) {}

  async runTurn(shopId: string, conversationId: string, now = new Date()): Promise<TurnOutcome> {
    const guard = await this.guards(shopId, conversationId);
    if (guard) return { status: 'skipped', reason: guard };
    if (await this.voiceNoteBeingRead(shopId, conversationId, now)) return { status: 'skipped', reason: 'waiting_transcription' };
    if (!(await this.claim(shopId, conversationId))) return { status: 'skipped', reason: 'turn_in_progress' };
    try {
      return await this.turn(shopId, conversationId, now);
    } finally {
      await this.release(shopId, conversationId);
    }
  }

  /**
   * Is a voice note of the burst still to be transcribed? The agent waits for it (up to `VOICE_WAIT_SECONDS` after it arrived;
   * after that it answers anyway and, seeing « non transcrit », asks the customer to write).
   */
  private async voiceNoteBeingRead(shopId: string, conversationId: string, now: Date): Promise<boolean> {
    const row = await this.database.db
      .selectFrom('messages')
      .select('id')
      .where('shop_id', '=', shopId)
      .where('conversation_id', '=', conversationId)
      .where('kind', '=', 'voice')
      .where('sender', '=', 'customer')
      .where('transcript', 'is', null)
      .where(sql<boolean>`payload->>'media_error' is null and payload->>'transcript_failed' is null`)
      .where('created_at', '>', new Date(now.getTime() - VOICE_WAIT_SECONDS * 1000))
      .where(sql<boolean>`seq > coalesce((select max(m.seq) from public.messages m where m.conversation_id = messages.conversation_id and m.shop_id = messages.shop_id and m.sender in ('ai', 'seller')), 0)`)
      .limit(1)
      .executeTakeFirst();
    return row !== undefined;
  }

  /** Why the agent must not answer now, if it must not. */
  private async guards(shopId: string, conversationId: string): Promise<SkipReason | null> {
    const row = await this.database.db
      .selectFrom('conversations')
      .innerJoin('shop_settings', 'shop_settings.shop_id', 'conversations.shop_id')
      .select(['conversations.mode', 'conversations.is_sandbox', 'shop_settings.ai_paused'])
      .where('conversations.id', '=', conversationId)
      .where('conversations.shop_id', '=', shopId)
      .executeTakeFirst();
    if (!row) return 'no_conversation';
    // The global pause stops what reaches customers; the sandbox reaches nobody, so the seller can still test while paused.
    if (row.ai_paused && !row.is_sandbox) return 'ai_paused';
    if (row.mode !== 'ai') return 'not_ai_mode';
    return null;
  }

  private async turn(shopId: string, conversationId: string, now: Date): Promise<TurnOutcome> {
    const timeZone = (await this.database.db.selectFrom('shops').select('timezone').where('id', '=', shopId).executeTakeFirstOrThrow()).timezone;
    const today = localClock(now, timeZone).date;
    const context = await this.context.build(this.database.db, shopId, conversationId, {
      now,
      findLearnedAnswers: (customerTexts) => this.knowledge.search(shopId, customerTexts, { conversationId }),
    });
    // Replayed turn, or the seller answered first: the last word is not the customer's.
    if (!context.awaitingReply) return { status: 'skipped', reason: 'nothing_to_answer' };

    const state = new TurnState(shopId, conversationId, context, today);
    const sandbox = context.conversation.sandbox;
    // A tap that browses the catalog (offers, a category, a product, a pack) is answered by the server: the menu and its photos,
    // with no AI call (exact names and prices, nothing to check, no cost).
    if (context.quickReplies && context.tappedChoice && isBrowseChoice(context.tappedChoice)) {
      const menu = await buildMenu(this.database.db, shopId, context.catalog, context.tappedChoice);
      if (menu) {
        await queueMenu(this.tools.menuDeps, state, menu);
        const draft: TurnDraft = { text: '', check: { result: 'passed', failures: [] }, state, context, model: 'menu', usage: { inputTokens: 0, cachedInputTokens: 0, outputTokens: 0 }, costDh: 0, durationMs: 0, sandbox };
        const delivery = await this.delivery.deliver(draft);
        return { status: 'replied', draft, ...delivery };
      }
    }
    // « تأكيد الطلب » under the summary: the server sends the order to the seller itself (seen with the real model: it answered
    // « your order is confirmed » and never called confirm_order). If it cannot (the order changed…), the model takes over.
    if (context.tappedChoice === CHOICE.confirm) {
      const result = await this.orders.submitForValidation(shopId, conversationId);
      if (result.ok) {
        state.submittedOrder = { number: result.order.number };
        state.calls.push({ name: 'confirm_order', input: { tapped: CHOICE.confirm }, output: { ok: true, orderNumber: result.order.number, status: 'to_validate' } });
        const draft: TurnDraft = { text: orderThanksPhrase(), check: { result: 'passed', failures: [] }, state, context, model: 'menu', usage: { inputTokens: 0, cachedInputTokens: 0, outputTokens: 0 }, costDh: 0, durationMs: 0, sandbox };
        const delivery = await this.delivery.deliver(draft);
        return { status: 'replied', draft, ...delivery };
      }
    }
    try {
      let first = await this.generate(shopId, conversationId, sandbox, context, state, context.messages);
      // The model sometimes completes the order and forgets the summary (seen with the real model): the server sends it.
      const lead = await this.ensureRecap(shopId, conversationId, state, context);
      if (lead) first = { ...first, text: lead };
      else if (!(await this.ensureHandoff(shopId, conversationId, state, context))) await this.ensureEscalation(shopId, conversationId, first.text, state, context);
      let failures = this.check(first.text, state, context);
      let text = first.text;
      let usage = first.usage;
      let costDh = first.costDh;
      let durationMs = first.durationMs;
      let result: TurnDraft['check']['result'] = 'passed';

      if (failures.length > 0) {
        // One more try, told why the first was refused.
        const reasons = failures.map((f) => f.detail).join(' ; ');
        // Named, not « dans sa langue »: told only that, the model kept answering in French (seen with the real model).
        const language = replyLanguageFor();
        const second = await this.generate(shopId, conversationId, sandbox, context, state, [
          ...context.messages,
          { role: 'assistant', content: first.text || '(réponse vide)' },
          { role: 'user', content: `[Contrôle automatique, ce n'est pas la cliente] Ta réponse a été refusée : ${reasons}. Écris UNE réponse corrigée pour la cliente, ${language}, sans parler de ce contrôle.` },
        ]);
        usage = addUsage(usage, second.usage);
        costDh += second.costDh;
        durationMs += second.durationMs;
        text = second.text;
        failures = this.check(second.text, state, context);
        result = failures.length === 0 ? 'retried' : 'blocked';
      }

      if (result === 'blocked') {
        const draft: TurnDraft = { text: waitingMessage(), check: { result, failures }, blockedText: text, state, context, model: first.model, usage, costDh, durationMs, sandbox };
        await this.block(shopId, conversationId, draft);
        const delivery = await this.delivery.deliver(draft);
        return { status: 'replied', draft, ...delivery };
      }
      // The first answer of a conversation comes with the main menu (offers, products, the seller), unless the model chose one.
      if (context.quickReplies && !context.shopReplied && !state.menu && !state.recap && !state.escalation && !state.handoff) await queueMenu(this.tools.menuDeps, state, mainMenu());
      const draft: TurnDraft = { text, check: { result, failures: [] }, state, context, model: first.model, usage, costDh, durationMs, sandbox };
      const delivery = await this.delivery.deliver(draft);
      return { status: 'replied', draft, ...delivery };
    } catch (error) {
      if (!(error instanceof BudgetExceededError)) throw error;
      await this.stopForBudget(shopId, conversationId, context);
      return { status: 'skipped', reason: 'budget_exceeded' };
    }
  }

  /**
   * She asks for an exchange, a return or a refund, or says the jewel arrived broken, and the model answered without handing over
   * (seen with the real model: « une vendeuse va s'en occuper » and nothing in « À traiter »). Returns true when it did hand over
   * or when the conversation is already with the seller.
   */
  private async ensureHandoff(shopId: string, conversationId: string, state: TurnState, context: SalesContext): Promise<boolean> {
    if (state.handoff || state.escalation) return true;
    const last = context.customerTexts.at(-1) ?? '';
    const kind = HANDOFF_WORDS.find(([, pattern]) => pattern.test(last))?.[0];
    if (!kind) return false;
    const result = await this.escalations.routeToHuman({ shopId, conversationId, kind, summary: `La cliente écrit : « ${last.slice(0, 300)} »`, aiSaid: undefined });
    state.handoff = { id: result.id, kind };
    return true;
  }

  /**
   * The model told her « je vérifie » and did not ask the seller (seen with the real model: « on livre le dimanche ? »). Nobody
   * would ever answer her: the question is created now, from her last message.
   */
  private async ensureEscalation(shopId: string, conversationId: string, text: string, state: TurnState, context: SalesContext): Promise<void> {
    if (state.escalation || state.handoff || state.recap || state.submittedOrder || !SAYS_CHECKING.test(text)) return;
    if (state.calls.some((call) => ['check_stock', 'get_delivery_fee', 'compute_total', 'negotiate', 'get_order_status'].includes(call.name))) return;
    const last = context.customerTexts.at(-1);
    if (!last) return;
    const result = await this.escalations.escalate({
      shopId,
      conversationId,
      reason: 'unknown',
      question: last.slice(0, 1000),
      questionFr: `La cliente demande : « ${last.slice(0, 300)} ». L'IA ne connaît pas la réponse.`,
    });
    state.escalation = { id: result.id, reason: 'unknown' };
  }

  /** The order is complete but no summary was asked for: queue it now. Returns the sentence that introduces it, or null. */
  private async ensureRecap(shopId: string, conversationId: string, state: TurnState, context: SalesContext): Promise<string | null> {
    if (state.recap || state.submittedOrder) return null;
    const lastDraftCall = [...state.calls].reverse().find((call) => call.name === 'upsert_order_draft');
    const output = lastDraftCall?.output as { ok?: boolean; missing?: unknown[] } | undefined;
    if (!output?.ok || output.missing === undefined || output.missing.length > 0) return null;
    const draft = await this.orders.currentDraft(this.database.db, shopId, conversationId);
    if (!draft || draft.missing.length > 0) return null;
    state.recap = await this.orders.recapFor(this.database.db, draft, CONFIRM_QUESTION, shopId);
    return recapLeadPhrase();
  }

  private async generate(shopId: string, conversationId: string, sandbox: boolean, context: SalesContext, state: TurnState, messages: ModelMessage[]) {
    const call = await this.ai.generateText(
      { shopId, conversationId, sandbox },
      { system: context.system, messages, tools: this.tools.forTurn(state), stopWhen: isStepCount(this.env.AI_MAX_STEPS), maxOutputTokens: MAX_OUTPUT_TOKENS, temperature: 0.3 },
    );
    return { text: call.value.text.trim(), usage: call.usage, costDh: call.costDh, durationMs: call.durationMs, model: call.model };
  }

  /** The check every reply passes. A reply with nothing to say and nothing to send (no photo, summary or escalation) fails too. */
  private check(text: string, state: TurnState, context: SalesContext): CheckFailure[] {
    // The same words twice in a row (seen: « je n'ai pas de photos » to a customer who had said which jewel she meant).
    if (text && context.lastAiText && text.length > 12 && plainWords(text) === plainWords(context.lastAiText)) {
      return [{ rule: 'form', detail: "tu viens de dire exactement la même chose à la cliente : ne te répète jamais. Réponds à ce qu'elle vient d'écrire autrement et plus précisément, ou demande-lui ce que tu n'as pas compris" }];
    }
    if (!text) {
      const hasPayload = state.media.length > 0 || state.recap !== null || state.escalation !== null || state.handoff !== null || state.submittedOrder !== null;
      if (!hasPayload) return [{ rule: 'form', detail: 'la réponse est vide : écris un court message à la cliente' }];
      return [];
    }
    // She gave her phone number: her details must be saved in this turn (seen with the real model: it answered with the total and
    // « I will register the order », and nothing was saved).
    const lastWords = (context.customerTexts.at(-1) ?? '').replace(/[\s.-]/g, '');
    if (MOROCCAN_MOBILE.test(lastWords) && !state.calls.some((c) => c.name === 'upsert_order_draft') && state.submittedOrder === null) {
      return [{ rule: 'form', detail: "elle vient de te donner son téléphone et ses coordonnées : appelle upsert_order_draft maintenant (articles, nom, téléphone, ville, adresse) ; ne dis pas que tu vas enregistrer la commande, enregistre-la" }];
    }
    return preSendCheck({
      text,
      allowedAmounts: allowedAmounts(new Set([...state.amounts, ...context.orders.flatMap((o) => [o.totalDh, o.deliveryFeeDh, ...o.items.map((i) => i.unitPriceDh)])]), context.catalog, context.cities),
      bannedPhrases: context.bannedPhrases,
      names: [...context.catalog.products.flatMap((p) => [p.name, ...p.altNames]), ...context.cities.flatMap((c) => [c.name, ...c.altNames])],
      knownPhones: context.knownPhones,
      // She was already greeted, and her last message is not a greeting: the answer does not greet again.
      noGreeting: Boolean(context.lastAiText) && !GREETING_FROM_CUSTOMER.test((context.customerTexts.at(-1) ?? '').trim()),
    }).failures;
  }

  /** The reply was refused twice: the agent does not answer, the customer gets the waiting message, the seller is asked. */
  private async block(shopId: string, conversationId: string, draft: TurnDraft): Promise<void> {
    const failure = draft.check.failures[0];
    const last = draft.context.customerTexts.at(-1) ?? '[message]';
    await this.escalations.escalate({
      shopId,
      conversationId,
      reason: 'blocked',
      question: last.slice(0, 1000),
      questionFr: `La réponse de l'IA a été bloquée par le contrôle (${draft.check.failures.map((f) => f.detail).join(' ; ')}). À vous de répondre à la cliente.`,
      blockedDraft: draft.blockedText?.slice(0, 4000),
      blockedPhrase: failure?.phrase ?? (failure ? RULE_LABEL[failure.rule] : 'contrôle'),
    });
    await this.database.transaction((tx) =>
      this.events.record(tx, { shopId, type: 'AgentReplyBlocked', actor: 'sales_agent', subjectType: 'conversation', subjectId: conversationId, payload: { reason: 'check', rules: draft.check.failures.map((f) => f.rule) } }),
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
