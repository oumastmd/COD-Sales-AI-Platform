import { BadRequestException, Inject, Injectable, Logger, ServiceUnavailableException, UnauthorizedException } from '@nestjs/common';
import { timingSafeEqual } from 'node:crypto';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';
import { DatabaseService } from '../../database/database.service.js';
import { QueueService } from '../../queue/queue.service.js';
import { isValidSignature } from './signature.js';
import { webhookEnvelope } from './webhook.schema.js';

export const PROCESS_WEBHOOK_QUEUE = 'process-webhook';

@Injectable()
export class WhatsappWebhookService {
  private readonly logger = new Logger(WhatsappWebhookService.name);

  constructor(
    private readonly database: DatabaseService,
    private readonly queue: QueueService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  /** `GET`: Meta checks that the callback URL is ours. Answers with the challenge, or refuses. */
  verifySubscription(mode: string | undefined, token: string | undefined, challenge: string | undefined): string {
    const expected = this.env.WHATSAPP_VERIFY_TOKEN;
    if (!expected) throw new ServiceUnavailableException('webhook not configured');
    const given = Buffer.from(token ?? '');
    const wanted = Buffer.from(expected);
    if (mode !== 'subscribe' || given.length !== wanted.length || !timingSafeEqual(given, wanted) || !challenge) {
      throw new UnauthorizedException('verification failed');
    }
    return challenge;
  }

  /**
   * `POST`: checks the signature of the raw body, keeps the webhook as received, queues its processing and returns at once
   * (Meta sends the webhook again if the answer is slow). A badly signed request is refused and nothing is stored.
   */
  async receive(rawBody: Buffer | undefined, signature: string | undefined): Promise<void> {
    const secret = this.env.WHATSAPP_APP_SECRET;
    if (!secret) throw new ServiceUnavailableException('webhook not configured');
    if (!isValidSignature(rawBody, signature, secret)) {
      this.logger.warn('webhook refused: bad signature');
      throw new UnauthorizedException('invalid signature');
    }
    let json: unknown;
    try {
      json = JSON.parse(rawBody!.toString('utf8'));
    } catch {
      throw new BadRequestException('body is not JSON');
    }
    const parsed = webhookEnvelope.safeParse(json);
    if (!parsed.success) {
      // Signed by Meta but not what we expect: keep it to look at, do not process it.
      await this.store(null, 'unexpected', json, new Date());
      this.logger.warn('webhook kept without processing: unexpected shape');
      return;
    }
    const change = parsed.data.entry[0]?.changes[0];
    const phoneNumberId = change?.value.metadata?.phone_number_id;
    const channel = phoneNumberId
      ? await this.database.db
          .selectFrom('whatsapp_channels')
          .select('shop_id')
          .where('phone_number_id', '=', phoneNumberId)
          .where('active', '=', true)
          .executeTakeFirst()
      : undefined;
    if (!channel) {
      await this.store(null, change?.field ?? null, json, new Date());
      this.logger.warn('webhook ignored: unknown WhatsApp number');
      return;
    }
    const id = await this.store(channel.shop_id, change?.field ?? null, json, null);
    await this.queue.enqueue(PROCESS_WEBHOOK_QUEUE, { eventId: id });
  }

  private async store(shopId: string | null, eventType: string | null, payload: unknown, processedAt: Date | null): Promise<string> {
    const row = await this.database.db
      .insertInto('whatsapp_webhook_events')
      .values({ shop_id: shopId, signature_valid: true, event_type: eventType, payload: JSON.stringify(payload), processed_at: processedAt })
      .returning('id')
      .executeTakeFirstOrThrow();
    return row.id;
  }
}
