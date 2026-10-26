import { Injectable, Logger, type OnModuleInit } from '@nestjs/common';
import { sql } from 'kysely';
import { DatabaseService } from '../../database/database.service.js';
import type { DeliveredEvent, EventSubscriber } from '../../events/event-subscriber.js';
import { EventsService } from '../../events/events.service.js';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';
import { BudgetExceededError } from '../ai/ai-pricing.js';
import { AiService } from '../ai/ai.service.js';
import { MediaStorageService } from '../whatsapp/media-storage.service.js';
import { TRANSCRIBE_FAILED_QUEUE, TRANSCRIBE_QUEUE, TRANSLATE_MESSAGE_QUEUE, TRANSLATE_QUESTION_QUEUE, TRANSLATE_HUMAN_QUEUE } from './queues.js';
import { assessTranscript, sameTranscript } from './transcript-quality.js';
import { needsFrenchTranslation, TranslationService } from './translation.service.js';

interface MessageJob {
  messageId: string;
}

const HINT = 'Message vocal WhatsApp en darija marocaine, parfois mélangée avec du français. Produits, prix, livraison, commande.';

async function mark(database: DatabaseService, messageId: string, patch: Record<string, unknown>): Promise<void> {
  await database.db
    .updateTable('messages')
    .set({ payload: sql`payload || ${JSON.stringify(patch)}::jsonb` })
    .where('id', '=', messageId)
    .where('transcript', 'is', null)
    .execute();
}

/**
 * Turns a customer's voice note into text, in her language, once the file is stored; adds the French translation for the
 * seller; and says when the transcript cannot be trusted (`payload.transcript_uncertain`) so the agent asks her to repeat
 * instead of guessing. Replayed, it does nothing once the transcript is there.
 */
@Injectable()
export class TranscribeHandler implements JobHandler<MessageJob>, OnModuleInit {
  private readonly logger = new Logger(TranscribeHandler.name);
  readonly queue = TRANSCRIBE_QUEUE;
  readonly queueOptions = { deadLetter: TRANSCRIBE_FAILED_QUEUE } as const;

  constructor(
    private readonly database: DatabaseService,
    private readonly ai: AiService,
    private readonly translation: TranslationService,
    private readonly storage: MediaStorageService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ messageId }: MessageJob): Promise<void> {
    const message = await this.database.db
      .selectFrom('messages')
      .innerJoin('conversations', (join) => join.onRef('conversations.id', '=', 'messages.conversation_id').onRef('conversations.shop_id', '=', 'messages.shop_id'))
      .select(['messages.id', 'messages.shop_id', 'messages.conversation_id', 'messages.kind', 'messages.media_path', 'messages.transcript', 'conversations.is_sandbox'])
      .where('messages.id', '=', messageId)
      .executeTakeFirst();
    if (!message || message.kind !== 'voice' || message.transcript !== null || !message.media_path) return;
    const context = { shopId: message.shop_id, conversationId: message.conversation_id, sandbox: message.is_sandbox };

    try {
      const audio = await this.storage.download(message.media_path);
      // First without the hint: on silence the hinted model writes a plausible customer message out of the hint itself
      // (measured on the real model), so only the plain pass may say whether she said anything.
      const heard = await this.ai.transcribe(context, audio);
      let text = heard.value.text.trim().slice(0, 4096);
      const assessment = assessTranscript(text, heard.value.durationSeconds);
      if (!assessment.uncertain) {
        // Then with it, for darija words and product names; kept only when it says the same thing as the plain pass.
        const hinted = (await this.ai.transcribe(context, audio, { hint: HINT })).value.text.trim().slice(0, 4096);
        if (hinted && sameTranscript(text, hinted)) text = hinted;
      }
      const translation = !assessment.uncertain && needsFrenchTranslation(text) ? await this.translation.toFrench(context, text) : null;
      const seconds = heard.value.durationSeconds ? Math.round(heard.value.durationSeconds) : null;
      await this.database.db
        .updateTable('messages')
        .set({
          transcript: text,
          translation_fr: translation,
          ...(seconds && seconds > 0 ? { duration_seconds: seconds } : {}),
          payload: sql`payload || ${JSON.stringify(assessment.uncertain ? { transcript_uncertain: assessment.reason } : {})}::jsonb`,
        })
        .where('id', '=', messageId)
        .where('transcript', 'is', null)
        .execute();
    } catch (error) {
      if (!(error instanceof BudgetExceededError)) throw error; // retried, then handed to the failed queue
      this.logger.warn(`message ${messageId}: voice note not transcribed, the monthly budget is used up`);
      await mark(this.database, messageId, { transcript_failed: 'budget_exceeded' });
    }
  }
}

/** The retries are over: the message says it was not transcribed, so the agent asks the customer to write. */
@Injectable()
export class TranscribeFailedHandler implements JobHandler<MessageJob>, OnModuleInit {
  private readonly logger = new Logger(TranscribeFailedHandler.name);
  readonly queue = TRANSCRIBE_FAILED_QUEUE;
  readonly queueOptions = { retryLimit: 0 } as const;

  constructor(
    private readonly database: DatabaseService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ messageId }: MessageJob): Promise<void> {
    this.logger.error(`message ${messageId}: transcription failed after all retries`);
    await mark(this.database, messageId, { transcript_failed: 'failed after several attempts' });
  }
}

/** The French translation of a customer's text message, for the seller. */
@Injectable()
export class TranslateMessageHandler implements JobHandler<MessageJob>, OnModuleInit {
  readonly queue = TRANSLATE_MESSAGE_QUEUE;

  constructor(
    private readonly database: DatabaseService,
    private readonly translation: TranslationService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ messageId }: MessageJob): Promise<void> {
    const message = await this.database.db
      .selectFrom('messages')
      .innerJoin('conversations', (join) => join.onRef('conversations.id', '=', 'messages.conversation_id').onRef('conversations.shop_id', '=', 'messages.shop_id'))
      .select(['messages.shop_id', 'messages.conversation_id', 'messages.kind', 'messages.body', 'messages.translation_fr', 'conversations.is_sandbox'])
      .where('messages.id', '=', messageId)
      .executeTakeFirst();
    if (!message || message.kind !== 'text' || message.translation_fr !== null || !message.body || !needsFrenchTranslation(message.body)) return;
    let translated: string | null;
    try {
      translated = await this.translation.toFrench({ shopId: message.shop_id, conversationId: message.conversation_id, sandbox: message.is_sandbox }, message.body);
    } catch (error) {
      if (error instanceof BudgetExceededError) return; // the seller reads the original
      throw error;
    }
    if (translated) await this.database.db.updateTable('messages').set({ translation_fr: translated }).where('id', '=', messageId).where('translation_fr', 'is', null).execute();
  }
}

/** A text message of a customer arrived: queue its translation. */
@Injectable()
export class TranslateTrigger implements EventSubscriber, OnModuleInit {
  readonly name = 'translation';
  readonly types = ['MessageReceived'] as const;

  constructor(
    private readonly jobs: QueueService,
    private readonly events: EventsService,
  ) {}

  onModuleInit(): void {
    this.events.subscribe(this);
  }

  async handle(event: DeliveredEvent): Promise<void> {
    const messageId = event.payload.messageId;
    if (event.payload.kind === 'text' && typeof messageId === 'string') await this.jobs.enqueue(TRANSLATE_MESSAGE_QUEUE, { messageId });
  }
}

interface QuestionJob {
  escalationId: string;
}

interface HumanRequestJob {
  requestId: string;
}

/** The Arabic text of a question of the AI and of its summary, for a seller whose app is in Arabic. */
@Injectable()
export class TranslateQuestionHandler implements JobHandler<QuestionJob>, OnModuleInit {
  readonly queue = TRANSLATE_QUESTION_QUEUE;

  constructor(
    private readonly database: DatabaseService,
    private readonly translation: TranslationService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ escalationId }: QuestionJob): Promise<void> {
    const escalation = await this.database.db
      .selectFrom('escalations')
      .select(['shop_id', 'conversation_id', 'from_sandbox', 'question_fr', 'question_ar', 'summary', 'summary_ar'])
      .where('id', '=', escalationId)
      .executeTakeFirst();
    if (!escalation) return;
    const context = { shopId: escalation.shop_id, conversationId: escalation.conversation_id, sandbox: escalation.from_sandbox };
    try {
      const question = escalation.question_ar === null && escalation.question_fr?.trim() ? await this.translation.toArabic(context, escalation.question_fr) : null;
      if (question) await this.database.db.updateTable('escalations').set({ question_ar: question }).where('id', '=', escalationId).where('question_ar', 'is', null).execute();
      const summary = escalation.summary_ar === null && escalation.summary.trim() ? await this.translation.toArabic(context, escalation.summary) : null;
      if (summary) await this.database.db.updateTable('escalations').set({ summary_ar: summary }).where('id', '=', escalationId).where('summary_ar', 'is', null).execute();
    } catch (error) {
      if (error instanceof BudgetExceededError) return; // the app shows the French text
      throw error;
    }
  }
}

/** The Arabic text of the summary of a request for a human. */
@Injectable()
export class TranslateHumanRequestHandler implements JobHandler<HumanRequestJob>, OnModuleInit {
  readonly queue = TRANSLATE_HUMAN_QUEUE;

  constructor(
    private readonly database: DatabaseService,
    private readonly translation: TranslationService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ requestId }: HumanRequestJob): Promise<void> {
    const request = await this.database.db
      .selectFrom('human_requests')
      .innerJoin('conversations', (join) => join.onRef('conversations.id', '=', 'human_requests.conversation_id').onRef('conversations.shop_id', '=', 'human_requests.shop_id'))
      .select(['human_requests.shop_id', 'human_requests.conversation_id', 'human_requests.summary', 'human_requests.summary_ar', 'conversations.is_sandbox'])
      .where('human_requests.id', '=', requestId)
      .executeTakeFirst();
    if (!request || request.summary_ar !== null || !request.summary.trim()) return;
    let translated: string | null;
    try {
      translated = await this.translation.toArabic({ shopId: request.shop_id, conversationId: request.conversation_id, sandbox: request.is_sandbox }, request.summary);
    } catch (error) {
      if (error instanceof BudgetExceededError) return;
      throw error;
    }
    if (translated) await this.database.db.updateTable('human_requests').set({ summary_ar: translated }).where('id', '=', requestId).where('summary_ar', 'is', null).execute();
  }
}

/** A question of the AI or a request for a human was created: queue its Arabic translation. */
@Injectable()
export class TranslateQuestionTrigger implements EventSubscriber, OnModuleInit {
  readonly name = 'question-translation';
  readonly types = ['EscalationCreated', 'HumanRequestCreated'] as const;

  constructor(
    private readonly jobs: QueueService,
    private readonly events: EventsService,
  ) {}

  onModuleInit(): void {
    this.events.subscribe(this);
  }

  async handle(event: DeliveredEvent): Promise<void> {
    if (event.type === 'EscalationCreated') await this.jobs.enqueue(TRANSLATE_QUESTION_QUEUE, { escalationId: event.subjectId }, { singletonKey: event.subjectId });
    else await this.jobs.enqueue(TRANSLATE_HUMAN_QUEUE, { requestId: event.subjectId }, { singletonKey: event.subjectId });
  }
}
