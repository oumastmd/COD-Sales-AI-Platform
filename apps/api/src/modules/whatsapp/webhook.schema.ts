import { z } from 'zod';

/**
 * Only the envelope is checked here: enough to find the shop and the kind of change. The messages and statuses inside are
 * read in step 5 and 8, one by one, so a single odd item never blocks the others. Unknown fields are kept (passthrough).
 */
export const webhookEnvelope = z.looseObject({
  object: z.literal('whatsapp_business_account'),
  entry: z
    .array(
      z.looseObject({
        id: z.string().optional(),
        changes: z.array(
          z.looseObject({
            field: z.string(),
            value: z.looseObject({ metadata: z.looseObject({ phone_number_id: z.string().min(1) }).optional() }),
          }),
        ),
      }),
    )
    .min(1),
});

export type WebhookEnvelope = z.infer<typeof webhookEnvelope>;
