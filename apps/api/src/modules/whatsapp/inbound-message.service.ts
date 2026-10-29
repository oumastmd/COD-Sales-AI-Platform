import { Injectable, Logger } from '@nestjs/common';
import { sql } from 'kysely';
import type { Db } from '../../database/database.service.js';
import { EventsService } from '../../events/events.service.js';
import type { InboundMessage } from './inbound-message.js';

// A conversation opened by a Click-to-WhatsApp ad is free for 72 hours (to be confirmed on real webhooks, step 9).
const AD_FREE_WINDOW_HOURS = 72;
const MAX_TEXT = 4096;

export interface RecordedMessage {
  /** False when the same webhook was received before: nothing was changed. */
  created: boolean;
  conversationId: string;
  /** The stored message, and whether it carries a file to fetch from Meta (voice, photo, video). */
  messageId?: string;
  hasMedia?: boolean;
}

/** Stores a message of a customer: her record, her conversation, the message itself (once), the ad she came from. */
@Injectable()
export class InboundMessageService {
  private readonly logger = new Logger(InboundMessageService.name);

  constructor(private readonly events: EventsService) {}

  async record(tx: Db, shopId: string, profileName: string | undefined, message: InboundMessage, phoneNumberId?: string): Promise<RecordedMessage> {
    const customerId = await this.customer(tx, shopId, message.from, profileName);
    const conversationId = await this.conversation(tx, shopId, customerId, phoneNumberId);
    const sentAt = new Date(Number(message.timestamp ?? Date.now() / 1000) * 1000);

    const row = await tx
      .insertInto('messages')
      .values({ shop_id: shopId, conversation_id: conversationId, sender: 'customer', wa_message_id: message.id, created_at: sentAt, ...inboundContent(message) })
      .onConflict((conflict) => conflict.columns(['shop_id', 'wa_message_id']).doNothing())
      .returning(['id', 'kind'])
      .executeTakeFirst();
    // A webhook Meta sent twice: stored once, nothing else changes.
    if (!row) return { created: false, conversationId };

    const adId = await this.adOf(tx, shopId, message);
    const conversation = await tx.selectFrom('conversations').select(['ad_id']).where('id', '=', conversationId).executeTakeFirstOrThrow();
    const newAd = adId !== null && adId !== conversation.ad_id;
    if (newAd) {
      // The ad line goes just before the first message it brought.
      await tx
        .insertInto('messages')
        .values({
          shop_id: shopId,
          conversation_id: conversationId,
          kind: 'system',
          sender: 'system',
          system_event: 'ad_arrival',
          payload: JSON.stringify({ ad_id: adId }),
          created_at: new Date(sentAt.getTime() - 1),
        })
        .execute();
    }

    await tx
      .updateTable('conversations')
      .set({
        unread_count: sql<number>`unread_count + 1`,
        last_activity_at: sql<Date>`greatest(last_activity_at, ${sentAt})`,
        last_customer_message_at: sql<Date>`greatest(coalesce(last_customer_message_at, ${sentAt}), ${sentAt})`,
        ...(newAd
          ? { ad_id: adId, free_until: sql<Date>`greatest(coalesce(free_until, ${sentAt}), ${new Date(sentAt.getTime() + AD_FREE_WINDOW_HOURS * 3600_000)})` }
          : {}),
      })
      .where('id', '=', conversationId)
      .execute();

    await this.events.record(tx, {
      shopId,
      type: 'MessageReceived',
      actor: 'customer',
      subjectType: 'conversation',
      subjectId: conversationId,
      payload: { messageId: row.id, kind: row.kind, customerId },
    });
    const hasMedia = (row.kind === 'voice' || row.kind === 'image' || row.kind === 'video') && Boolean(mediaIdOf(message));
    return { created: true, conversationId, messageId: row.id, hasMedia };
  }

  private async customer(tx: Db, shopId: string, waId: string, profileName: string | undefined): Promise<string> {
    const name = (profileName ?? '').trim().slice(0, 120) || waId;
    await tx
      .insertInto('customers')
      .values({ shop_id: shopId, wa_id: waId, name, avatar_hue: Number(BigInt(waId) % 7n) })
      .onConflict((conflict) => conflict.columns(['shop_id', 'wa_id']).doNothing())
      .execute();
    const row = await tx.selectFrom('customers').select('id').where('shop_id', '=', shopId).where('wa_id', '=', waId).executeTakeFirstOrThrow();
    return row.id;
  }

  /** The conversation of the customer, tied to the number she wrote to (the replies leave from it). */
  private async conversation(tx: Db, shopId: string, customerId: string, phoneNumberId: string | undefined): Promise<string> {
    const channel = phoneNumberId
      ? await tx.selectFrom('whatsapp_channels').select('id').where('shop_id', '=', shopId).where('phone_number_id', '=', phoneNumberId).executeTakeFirst()
      : undefined;
    await tx
      .insertInto('conversations')
      .values({ shop_id: shopId, customer_id: customerId, channel_id: channel?.id ?? null })
      .onConflict((conflict) => conflict.columns(['shop_id', 'customer_id']).doNothing())
      .execute();
    const row = await tx
      .selectFrom('conversations')
      .select(['id', 'channel_id'])
      .where('shop_id', '=', shopId)
      .where('customer_id', '=', customerId)
      .executeTakeFirstOrThrow();
    if (channel && row.channel_id !== channel.id) {
      await tx.updateTable('conversations').set({ channel_id: channel.id }).where('id', '=', row.id).execute();
    }
    return row.id;
  }

  /** The ad of a message that comes from a Click-to-WhatsApp ad, if we know it. */
  private async adOf(tx: Db, shopId: string, message: InboundMessage): Promise<string | null> {
    const externalId = message.referral?.source_id;
    if (!externalId) return null;
    const ad = await tx.selectFrom('ads').select('id').where('shop_id', '=', shopId).where('external_id', '=', externalId).executeTakeFirst();
    if (!ad) this.logger.warn(`message from an unknown ad (${externalId.slice(0, 40)})`);
    return ad?.id ?? null;
  }
}

/** Maps the message of Meta onto the columns of `messages`; what we cannot show is stored as « unsupported », never dropped. */
export function inboundContent(message: InboundMessage) {
  const referral = message.referral ? { referral: message.referral } : {};
  const file = (part: { id?: string | undefined; mime_type?: string | undefined } | undefined) => ({
    wa_media_id: part?.id ?? null,
    wa_mime_type: part?.mime_type ?? null,
  });
  switch (message.type) {
    case 'text':
      return { kind: 'text' as const, body: (message.text?.body ?? '').slice(0, MAX_TEXT), payload: JSON.stringify(referral) };
    case 'interactive': {
      // A tap is a text message to everyone (the app, the agent): its title, and what was tapped in the payload.
      const reply = message.interactive?.button_reply ?? message.interactive?.list_reply;
      if (!reply) return { kind: 'unsupported' as const, payload: JSON.stringify({ wa_type: 'interactive' }) };
      return { kind: 'text' as const, body: reply.title.slice(0, MAX_TEXT), payload: JSON.stringify({ reply: { id: reply.id.slice(0, 256), title: reply.title } }) };
    }
    case 'button':
      return { kind: 'text' as const, body: (message.button?.text ?? '').slice(0, MAX_TEXT), payload: JSON.stringify({ reply: { id: (message.button?.payload ?? '').slice(0, 256), title: message.button?.text ?? '' } }) };
    case 'audio':
      return { kind: 'voice' as const, payload: JSON.stringify({ ...file(message.audio), ...referral }) };
    case 'image':
      return { kind: 'image' as const, body: message.image?.caption?.slice(0, MAX_TEXT) ?? null, payload: JSON.stringify({ ...file(message.image), ...referral }) };
    case 'video':
      return { kind: 'video' as const, body: message.video?.caption?.slice(0, MAX_TEXT) ?? null, payload: JSON.stringify({ ...file(message.video), ...referral }) };
    case 'location':
      if (message.location) {
        const { latitude, longitude, name, address } = message.location;
        return { kind: 'location' as const, payload: JSON.stringify({ latitude, longitude, ...(name ? { name } : {}), ...(address ? { address } : {}) }) };
      }
      return { kind: 'unsupported' as const, payload: JSON.stringify({ wa_type: 'location' }) };
    default:
      return { kind: 'unsupported' as const, payload: JSON.stringify({ wa_type: message.type }) };
  }
}

const mediaIdOf = (message: InboundMessage): string | undefined => (message.audio ?? message.image ?? message.video)?.id;
