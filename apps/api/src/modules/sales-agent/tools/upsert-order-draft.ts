import { z } from 'zod';
import { normalizeMoroccanPhone } from '../../../text/phone.js';
import type { DraftChanges } from '../../orders/order-draft.service.js';
import { CITY_NOT_GIVEN, cityWasGiven, defineTool, type ToolDeps } from './tool-kit.js';
import { BAD_REF_HINT, itemsSchema } from './compute-total.js';
import type { TurnState } from './turn-state.js';

export const upsertOrderDraft = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'upsert_order_draft',
    "Crée la commande en cours ou la complète avec ce que la cliente vient de donner (articles, nom, téléphone, ville, adresse). N'envoie que les champs donnés. Les montants sont recalculés par le serveur. Renvoie ce qui manque encore.",
    z.object({
      items: itemsSchema.optional().describe('La liste COMPLÈTE des articles de la commande (elle remplace la précédente)'),
      recipient_name: z.string().min(1).max(120).optional(),
      recipient_phone: z.string().max(40).optional().describe('Téléphone marocain tel que la cliente l\'a écrit'),
      city_text: z.string().max(120).optional().describe('Ville de livraison telle que la cliente l\'a écrite'),
      address: z.string().min(1).max(500).optional(),
    }),
    async (input) => {
      const problems: string[] = [];
      const changes: DraftChanges = {};
      if (input.items) changes.items = input.items.map((i) => ({ ref: i.variant, quantity: i.quantity }));
      if (input.recipient_name) changes.recipientName = input.recipient_name.trim();
      if (input.address) changes.address = input.address.trim();
      if (input.recipient_phone !== undefined) {
        const phone = normalizeMoroccanPhone(input.recipient_phone);
        if (phone) changes.recipientPhone = phone;
        else problems.push('invalid_phone : demande gentiment un numéro marocain valide (06… ou 07…)');
      }
      if (input.city_text) {
        const match = await deps.delivery.resolveCity(deps.database.db, state.shopId, input.city_text);
        if (!(await cityWasGiven(deps, state, [input.city_text, ...(match.status === 'unknown' ? [] : [match.city.name, ...match.city.altNames])]))) problems.push(`${CITY_NOT_GIVEN.error} : ${CITY_NOT_GIVEN.next}`);
        else if (match.status === 'found') changes.city = match.city;
        else problems.push(`city_${match.status} : ne cite aucun tarif, appelle escalate avec reason city`);
      }
      const result = await deps.orders.upsertDraft(state.shopId, state.conversationId, changes, state.today);
      if (!result.ok) {
        const hint: Record<string, string> = {
          order_locked: 'la commande est déjà chez la vendeuse : pour la modifier, appelle handoff_to_human',
          out_of_stock: 'plus assez de stock pour cette quantité : propose une autre variante',
          unknown_ref: BAD_REF_HINT,
        };
        return { ...result, next: hint[result.error] };
      }
      const o = result.order;
      return {
        ok: true,
        order: {
          number: o.number,
          items: o.items.map((i) => ({ ref: i.ref, name: i.name, finish: i.metal, size: i.sizeLabel, quantity: i.quantity, unitPriceDh: i.unitPriceDh })),
          recipient: o.recipientName,
          phone: o.recipientPhone,
          city: o.cityName,
          address: o.address,
          subtotalDh: o.subtotalDh,
          discountDh: o.discountDh,
          deliveryFeeDh: o.deliveryFeeDh,
          totalDh: o.totalDh,
        },
        missing: o.missing,
        problems,
        ...(o.missing.length === 0 && problems.length === 0 ? { next: 'tout est enregistré : appelle request_confirmation maintenant, dans ce même tour' } : {}),
      };
    },
  );
