import { Injectable, Logger } from '@nestjs/common';
import { sql } from 'kysely';
import type { Db } from '../../database/database.service.js';
import { CostsService } from '../costs/costs.service.js';
import { shouldApplyStatus, type StatusItem } from './message-status.js';

/** A status for a message we have not stored (yet): the caller retries if the webhook is recent, ignores it otherwise. */
export class UnknownMessageError extends Error {
  constructor(readonly wamid: string) {
    super(`status for an unknown message ${wamid}`);
  }
}

/** Applies the delivery statuses Meta sends for the shop's messages, and what each one cost. */
@Injectable()
export class MessageStatusService {
  private readonly logger = new Logger(MessageStatusService.name);

  constructor(private readonly costs: CostsService) {}

  async apply(tx: Db, shopId: string, item: StatusItem): Promise<void> {
    const message = await tx
      .selectFrom('messages')
      .select(['id', 'conversation_id', 'created_at', 'status', 'cost_dh', 'billable', 'pricing_category', 'payload'])
      .where('shop_id', '=', shopId)
      .where('wa_message_id', '=', item.id)
      .forUpdate()
      .executeTakeFirst();
    if (!message) throw new UnknownMessageError(item.id);

    const changes: Record<string, unknown> = {};
    if (shouldApplyStatus(message.status, item.status)) {
      changes.status = item.status;
      if (item.status === 'failed') {
        const error = item.errors?.[0];
        changes.payload = sql`payload || ${JSON.stringify({ send_error: error?.title ?? error?.message ?? 'WhatsApp could not deliver the message', ...(error?.code ? { send_error_code: error.code } : {}) })}::jsonb`;
      }
    }

    let costChanged = false;
    if (item.pricing) {
      const cost = this.costs.whatsappMessageCostDh({ billable: item.pricing.billable, category: item.pricing.category });
      if (item.pricing.billable !== undefined && item.pricing.billable !== message.billable) changes.billable = item.pricing.billable;
      if (item.pricing.category !== undefined && item.pricing.category !== message.pricing_category) changes.pricing_category = item.pricing.category;
      if (cost !== null && message.cost_dh !== null ? Number(message.cost_dh) !== cost : cost !== null) {
        changes.cost_dh = cost;
        costChanged = true;
      } else if (cost === null && item.pricing.billable) {
        this.logger.warn(`no price configured for the WhatsApp category « ${item.pricing.category ?? '?'} »: cost left empty`);
      }
      if (changes.billable !== undefined || changes.pricing_category !== undefined) costChanged = true;
    }

    if (Object.keys(changes).length === 0) return;
    await tx.updateTable('messages').set(changes).where('id', '=', message.id).execute();
    if (costChanged) await this.costs.rollUp(tx, shopId, message.conversation_id, message.created_at);
  }
}
