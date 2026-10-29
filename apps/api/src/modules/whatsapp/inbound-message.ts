import { z } from 'zod';

/** The part of a Meta message the backend reads. Every field is optional on purpose: one odd message must never block the rest. */
const media = z.looseObject({ id: z.string().optional(), mime_type: z.string().optional(), sha256: z.string().optional(), caption: z.string().optional() });

export const inboundMessage = z.looseObject({
  id: z.string().min(1),
  from: z.string().regex(/^[0-9]{8,15}$/),
  timestamp: z.string().regex(/^[0-9]+$/).optional(),
  type: z.string(),
  text: z.looseObject({ body: z.string() }).optional(),
  audio: media.optional(),
  image: media.optional(),
  video: media.optional(),
  // A tap on a reply button or a list row we sent; `button` is the tap on a template's quick-reply button.
  interactive: z.looseObject({ type: z.string().optional(), button_reply: z.looseObject({ id: z.string(), title: z.string() }).optional(), list_reply: z.looseObject({ id: z.string(), title: z.string(), description: z.string().optional() }).optional() }).optional(),
  button: z.looseObject({ payload: z.string().optional(), text: z.string().optional() }).optional(),
  location: z.looseObject({ latitude: z.number(), longitude: z.number(), name: z.string().optional(), address: z.string().optional() }).optional(),
  referral: z.looseObject({ source_id: z.string().optional(), source_type: z.string().optional(), headline: z.string().optional() }).optional(),
});
export type InboundMessage = z.infer<typeof inboundMessage>;

export const messagesValue = z.looseObject({
  metadata: z.looseObject({ phone_number_id: z.string() }),
  contacts: z.array(z.looseObject({ wa_id: z.string(), profile: z.looseObject({ name: z.string().optional() }).optional() })).optional(),
  messages: z.array(z.unknown()).optional(),
  statuses: z.array(z.unknown()).optional(),
});
