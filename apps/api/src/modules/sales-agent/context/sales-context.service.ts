import { createHash } from 'node:crypto';
import { replyLanguageFor } from '../../../text/language.js';
import { Injectable, NotFoundException } from '@nestjs/common';
import type { ModelMessage } from 'ai';
import type { Db } from '../../../database/database.service.js';
import type { ConversationLanguage } from '../../../database/types.js';
import { CatalogService, type ShopCatalog } from '../../catalog/catalog.service.js';
import { DeliveryService, type DeliveryCity } from '../../delivery/delivery.service.js';
import type { LearnedAnswer } from '../../knowledge/knowledge.service.js';
import { isQuietTime, localClock } from './clock.js';
import { buildFixedPart } from './fixed-part.js';
import { toModelMessages, type HistoryMessage } from './history.js';
import { loadCustomerOrders, type CustomerOrder } from './customer-orders.js';
import { variantLabel } from '../../catalog/catalog.service.js';
import { buildVariablePart, type OrderInContext } from './variable-part.js';
import { PROMPT_VERSION } from '../prompt/v2.js';

/** Messages read for the prompt (the last ones; older ones live in the summary). */
const HISTORY_LIMIT = 10;
/** Enough rows to find a whole burst of the customer's messages. */
const HISTORY_FETCH = 40;

export interface SalesContext {
  promptVersion: string;
  /** Fixed part: identical bytes from one call to the next while the shop's data does not change (it is cached by OpenAI). */
  system: string;
  /** Variable context, then the last messages as chat turns; the last one is the customer's. */
  messages: ModelMessage[];
  /** What the pre-send check and the tools compare numbers with. */
  catalog: ShopCatalog;
  cities: DeliveryCity[];
  conversation: { id: string; customerId: string; language: ConversationLanguage; mode: string; sandbox: boolean; activeOrderId: string | null };
  quietHours: boolean;
  /** `messages.seq` of the customer's last message read for this turn, and whether it is the last message of the conversation. */
  lastCustomerSeq: string | null;
  awaitingReply: boolean;
  /** Answers the seller asked the AI to remember that fit this question (they are in the prompt). */
  learnedAnswers: LearnedAnswer[];
  /** The ad the customer came from, if any. */
  ad: { name: string; productName: string | null } | null;
  /** What the pre-send check needs. */
  bannedPhrases: string[];
  /** The customer's last messages (text, and voice by transcript), oldest first. */
  customerTexts: string[];
  /**
   * What decides the language and the SCRIPT of the reply: her last WRITTEN messages. A voice note is transcribed in Arabic letters
   * even when she writes in Latin letters (seen: a customer writing in Latin got Arabic answers after one voice note), so the
   * transcripts count only when she has never written.
   */
  languageTexts: string[];
  /** What the shop (the AI) last wrote to her, to refuse an answer that repeats it word for word. */
  lastAiText: string | null;
  /** Orders this customer already placed (their amounts may be quoted). */
  orders: CustomerOrder[];
  /** Phone numbers already in the conversation, as digits. */
  knownPhones: string[];
  /** Clickable menus are on for this shop. */
  quickReplies: boolean;
  /** The shop (AI or seller) already wrote in this conversation. */
  shopReplied: boolean;
  /** The id of the button or row she tapped, when her new message is that tap alone. */
  tappedChoice: string | null;
}

export interface BuildContextOptions {
  now?: Date;
  /** Finds the learned answers for what the customer just wrote (called once the burst is known). */
  findLearnedAnswers?: (customerTexts: string[]) => Promise<LearnedAnswer[]>;
}

@Injectable()
export class SalesContextService {
  constructor(
    private readonly catalogs: CatalogService,
    private readonly delivery: DeliveryService,
  ) {}

  async build(db: Db, shopId: string, conversationId: string, options: BuildContextOptions = {}): Promise<SalesContext> {
    const now = options.now ?? new Date();
    const shop = await db
      .selectFrom('shops')
      .innerJoin('shop_settings', 'shop_settings.shop_id', 'shops.id')
      .select(['shops.name', 'shops.timezone', 'shop_settings.ai_tone', 'shop_settings.use_emojis', 'shop_settings.store_kind', 'shop_settings.store_profile', 'shop_settings.ai_instructions', 'shop_settings.quality_sheet', 'shop_settings.return_policy', 'shop_settings.free_delivery_from_dh', 'shop_settings.quiet_hours_enabled', 'shop_settings.quiet_start', 'shop_settings.quiet_end', 'shop_settings.quick_replies_enabled'])
      .where('shops.id', '=', shopId)
      .executeTakeFirst();
    if (!shop) throw new NotFoundException('shop not found');
    const conversation = await db
      .selectFrom('conversations')
      .innerJoin('customers', (join) => join.onRef('customers.id', '=', 'conversations.customer_id').onRef('customers.shop_id', '=', 'conversations.shop_id'))
      .select(['conversations.id', 'conversations.mode', 'conversations.language', 'customers.id as customer_id', 'customers.wa_id as customer_wa_id', 'customers.phone as customer_phone', 'conversations.summary', 'conversations.ad_id', 'conversations.active_order_id', 'conversations.is_sandbox', 'customers.name as customer_name', 'customers.city as customer_city'])
      .where('conversations.id', '=', conversationId)
      .where('conversations.shop_id', '=', shopId)
      .executeTakeFirst();
    if (!conversation) throw new NotFoundException('conversation not found');

    const clock = localClock(now, shop.timezone);
    const [catalog, cities] = await Promise.all([this.catalogs.catalogFor(db, shopId, clock.date), this.delivery.cities(db, shopId)]);

    const quietStart = String(shop.quiet_start).slice(0, 5);
    const quietEnd = String(shop.quiet_end).slice(0, 5);
    const quiet = shop.quiet_hours_enabled && isQuietTime(clock.time, quietStart, quietEnd);

    const ad = conversation.ad_id
      ? await db
          .selectFrom('ads')
          .leftJoin('products', (join) => join.onRef('products.id', '=', 'ads.product_id').onRef('products.shop_id', '=', 'ads.shop_id'))
          .leftJoin('variants', (join) => join.onRef('variants.id', '=', 'ads.variant_id').onRef('variants.shop_id', '=', 'ads.shop_id'))
          .select(['ads.name', 'products.name as product_name', 'variants.option1', 'variants.option2'])
          .where('ads.id', '=', conversation.ad_id)
          .where('ads.shop_id', '=', shopId)
          .executeTakeFirst()
      : undefined;

    const customerOrders = await loadCustomerOrders(db, shopId, conversation.customer_id, { sandbox: conversation.is_sandbox, timeZone: shop.timezone });
    const order = conversation.active_order_id ? await this.orderInContext(db, shopId, conversation.active_order_id) : null;

    const rows = await db
      .selectFrom('messages')
      .leftJoin('products', (join) => join.onRef('products.id', '=', 'messages.product_id').onRef('products.shop_id', '=', 'messages.shop_id'))
      .leftJoin('variants', (join) => join.onRef('variants.id', '=', 'messages.variant_id').onRef('variants.shop_id', '=', 'messages.shop_id'))
      .select(['messages.seq', 'messages.kind', 'messages.sender', 'messages.body', 'messages.transcript', 'variants.option1', 'variants.option2', 'messages.payload', 'products.name as product_name'])
      .where('messages.conversation_id', '=', conversationId)
      .where('messages.shop_id', '=', shopId)
      .orderBy('messages.created_at', 'desc')
      .orderBy('messages.seq', 'desc')
      .limit(HISTORY_FETCH)
      .execute();
    const history: HistoryMessage[] = rows
      .reverse()
      .map((r) => ({ seq: String(r.seq), kind: r.kind, sender: r.sender, body: r.body, transcript: r.transcript, productName: r.product_name, variantLabel: variantLabel(r.option1, r.option2), payload: r.payload as Record<string, unknown> }));

    const banned = await db.selectFrom('banned_phrases').select('phrase').where('shop_id', '=', shopId).orderBy('phrase').execute();
    const customerTexts = history
      .filter((m) => m.sender === 'customer')
      .slice(-5)
      .map((m) => (m.kind === 'voice' ? (m.payload.transcript_uncertain ? null : m.transcript) : m.kind === 'text' ? m.body : null))
      .filter((t): t is string => !!t);
    const written = history
      .filter((m) => m.sender === 'customer' && m.kind === 'text' && !!m.body)
      .slice(-5)
      .map((m) => m.body as string);
    const languageTexts = written.length > 0 ? written : customerTexts;
    // The numbers of her own orders are data the reply may quote (in the sandbox they have 8 digits and look like a phone number).
    const knownPhones = [conversation.customer_wa_id, conversation.customer_phone, order?.recipientPhone, ...customerOrders.map((o) => String(o.number))].filter((p): p is string => !!p).map((p) => p.replace(/\D/g, ''));
    const lastReadable = [...history].reverse().find((m) => m.kind !== 'system');
    const lastCustomer = [...history].reverse().find((m) => m.sender === 'customer');

    // Learned answers are found on her words and, when ready, their French translation (darija in Latin letters matches poorly).
    const searchTexts = history
      .filter((m) => m.sender === 'customer' && !m.payload.transcript_uncertain)
      .slice(-5)
      .map((m) => (m.kind === 'voice' ? m.transcript : m.kind === 'text' ? m.body : null))
      .filter((t): t is string => !!t);
    const learnedAnswers = options.findLearnedAnswers && searchTexts.length > 0 ? await options.findLearnedAnswers(searchTexts) : [];

    const variable = buildVariablePart({
      clock,
      timeZone: shop.timezone,
      quiet: { active: quiet, start: quietStart, end: quietEnd },
      customer: { name: conversation.customer_name, city: conversation.customer_city },
      language: conversation.language,
      replyLanguage: replyLanguageFor(),
      ad: ad ? { name: ad.name, productName: ad.product_name, variantLabel: variantLabel(ad.option1, ad.option2) } : null,
      order,
      orders: customerOrders,
      summary: conversation.summary,
      learnedAnswers,
    });

    return {
      // Which instructions of the seller wrote the answer: the version, then the start of their hash.
      promptVersion: shop.ai_instructions.trim() ? `${PROMPT_VERSION}+${createHash('sha256').update(shop.ai_instructions.trim()).digest('hex').slice(0, 8)}` : PROMPT_VERSION,
      system: buildFixedPart({ shop: { name: shop.name, tone: shop.ai_tone, useEmojis: shop.use_emojis, storeKind: shop.store_kind, storeProfile: shop.store_profile, aiInstructions: shop.ai_instructions, qualitySheet: shop.quality_sheet, returnPolicy: shop.return_policy, freeDeliveryFromDh: shop.free_delivery_from_dh === null ? null : Number(shop.free_delivery_from_dh) }, catalog, cities }),
      messages: [{ role: 'user', content: variable }, ...toModelMessages(history, HISTORY_LIMIT)],
      catalog,
      cities,
      conversation: { id: conversation.id, customerId: conversation.customer_id, language: conversation.language, mode: conversation.mode, sandbox: conversation.is_sandbox, activeOrderId: conversation.active_order_id },
      quietHours: quiet,
      lastCustomerSeq: lastCustomer?.seq ?? null,
      awaitingReply: lastReadable?.sender === 'customer',
      learnedAnswers,
      ad: ad ? { name: ad.name, productName: ad.product_name } : null,
      bannedPhrases: banned.map((b) => b.phrase),
      customerTexts,
      languageTexts,
      orders: customerOrders,
      lastAiText: [...history].reverse().find((m) => m.sender === 'ai' && m.kind === 'text' && !!m.body)?.body ?? null,
      knownPhones,
      quickReplies: shop.quick_replies_enabled,
      shopReplied: history.some((m) => m.sender === 'ai' || m.sender === 'seller'),
      tappedChoice: tappedChoice(history),
    };
  }

  private async orderInContext(db: Db, shopId: string, orderId: string): Promise<OrderInContext | null> {
    const order = await db.selectFrom('orders').selectAll().where('id', '=', orderId).where('shop_id', '=', shopId).executeTakeFirst();
    if (!order) return null;
    const items = await db.selectFrom('order_items').selectAll().where('order_id', '=', orderId).where('shop_id', '=', shopId).orderBy('position').orderBy('created_at').execute();
    return {
      number: order.number,
      status: order.status,
      recipientName: order.recipient_name,
      recipientPhone: order.recipient_phone,
      cityName: order.city_name,
      address: order.address,
      totalDh: Number(order.total_dh),
      items: items.map((i) => ({ name: i.product_name, variantLabel: i.variant_label, quantity: i.quantity, unitPriceDh: Number(i.unit_price_dh) })),
    };
  }
}


/** The tap that is her whole new burst (one message after the shop's last one), or null. */
function tappedChoice(history: HistoryMessage[]): string | null {
  const readable = history.filter((m) => m.kind !== 'system');
  const last = readable.at(-1);
  const before = readable.at(-2);
  if (!last || last.sender !== 'customer' || (before && before.sender === 'customer')) return null;
  const id = (last.payload.reply as { id?: unknown } | undefined)?.id;
  return typeof id === 'string' ? id : null;
}
