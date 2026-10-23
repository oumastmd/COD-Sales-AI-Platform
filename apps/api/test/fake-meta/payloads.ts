// Fake Meta (the WhatsApp Cloud API): builds webhooks shaped like the real ones and signs them like Meta does.
// Plain TypeScript with no framework: used by the tests and by `npm run sim` (scripts/simulate.ts).
// The field names follow Meta's documentation; step 9 compares them with real webhooks.
import { createHmac } from 'node:crypto';

export interface SimContext {
  /** `metadata.phone_number_id` of the shop's WhatsApp number. */
  phoneNumberId: string;
  displayPhone?: string;
  /** The customer: WhatsApp id (digits) and profile name. */
  from: string;
  profileName?: string;
}

let counter = 0;
export const newWamid = (): string => `wamid.SIM${Date.now().toString(36)}${(counter++).toString(36)}`;
const now = (): string => String(Math.floor(Date.now() / 1000));

type Message = Record<string, unknown>;

function envelope(ctx: SimContext, value: Record<string, unknown>) {
  return {
    object: 'whatsapp_business_account',
    entry: [
      {
        id: '200000000000001',
        changes: [
          {
            field: 'messages',
            value: {
              messaging_product: 'whatsapp',
              metadata: { display_phone_number: ctx.displayPhone ?? '212600000000', phone_number_id: ctx.phoneNumberId },
              ...value,
            },
          },
        ],
      },
    ],
  };
}

function inbound(ctx: SimContext, message: Message) {
  return envelope(ctx, {
    contacts: [{ profile: { name: ctx.profileName ?? 'Rania' }, wa_id: ctx.from }],
    messages: [{ from: ctx.from, id: newWamid(), timestamp: now(), ...message }],
  });
}

export const text = (ctx: SimContext, body: string) => inbound(ctx, { type: 'text', text: { body } });

export const voice = (ctx: SimContext, mediaId = 'media-voice-1') =>
  inbound(ctx, { type: 'audio', audio: { id: mediaId, mime_type: 'audio/ogg; codecs=opus', sha256: 'sim', voice: true } });

export const image = (ctx: SimContext, caption?: string, mediaId = 'media-image-1') =>
  inbound(ctx, { type: 'image', image: { id: mediaId, mime_type: 'image/jpeg', sha256: 'sim', ...(caption ? { caption } : {}) } });

export const video = (ctx: SimContext, mediaId = 'media-video-1') =>
  inbound(ctx, { type: 'video', video: { id: mediaId, mime_type: 'video/mp4', sha256: 'sim' } });

export const location = (ctx: SimContext, latitude = 30.4278, longitude = -9.5981) =>
  inbound(ctx, { type: 'location', location: { latitude, longitude, name: 'Agadir', address: 'Hay Dakhla' } });

/** A first message from a Click-to-WhatsApp ad: the message carries a `referral` naming the ad. */
export const adReply = (ctx: SimContext, adExternalId: string, body = 'Salam, bghit nchouf had l’bague') =>
  inbound(ctx, {
    type: 'text',
    text: { body },
    referral: {
      source_url: `https://fb.me/${adExternalId}`,
      source_id: adExternalId,
      source_type: 'ad',
      headline: 'Bague Soleil',
      body: 'Livraison partout au Maroc',
      media_type: 'image',
      ctwa_clid: 'sim-click-id',
    },
  });

export type SimStatus = 'sent' | 'delivered' | 'read' | 'failed';

/** A delivery status of a message the shop sent; `billable` and `category` come with `pricing` as Meta sends them. */
export function status(
  ctx: SimContext,
  wamid: string,
  state: SimStatus,
  options: { billable?: boolean; category?: string; errorCode?: number } = {},
) {
  return envelope(ctx, {
    statuses: [
      {
        id: wamid,
        status: state,
        timestamp: now(),
        recipient_id: ctx.from,
        ...(state === 'sent'
          ? {
              conversation: { id: 'sim-conversation', origin: { type: options.category ?? 'service' } },
              pricing: { billable: options.billable ?? false, pricing_model: 'PMP', category: options.category ?? 'service' },
            }
          : {}),
        ...(state === 'failed' ? { errors: [{ code: options.errorCode ?? 131047, title: 'Re-engagement message' }] } : {}),
      },
    ],
  });
}

/** The exact bytes to send and the matching `X-Hub-Signature-256`: the signature covers these bytes, not the object. */
export function sign(payload: unknown, appSecret: string): { body: string; signature: string } {
  const body = JSON.stringify(payload);
  return { body, signature: 'sha256=' + createHmac('sha256', appSecret).update(body).digest('hex') };
}
