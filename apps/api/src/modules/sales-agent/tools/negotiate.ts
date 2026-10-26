import { z } from 'zod';
import type { Db } from '../../../database/database.service.js';
import { priceOrder } from '../../catalog/pricing.js';
import { decideConcession } from '../negotiation.js';
import { asPricingRef, BAD_REF_HINT, itemsSchema } from './compute-total.js';
import { CITY_NOT_GIVEN, cityWasGiven, defineTool, type ToolDeps } from './tool-kit.js';
import type { TurnState } from './turn-state.js';

const ARABIC_DIGITS = '٠١٢٣٤٥٦٧٨٩';
const round4 = (value: number): number => Math.round(value * 10_000) / 10_000;

/** Every number written in a text, Arabic-Indic digits included. */
function numbersIn(text: string): number[] {
  const plain = text.replace(/[٠-٩]/g, (d) => String(ARABIC_DIGITS.indexOf(d)));
  return (plain.match(/\d+(?:[.,]\d+)?/g) ?? []).map((n) => Number(n.replace(',', '.'))).filter(Number.isFinite);
}

/** Did the seller herself write this amount in this conversation (her own messages, or her answer relayed by the AI)? */
async function sellerWrote(db: Db, shopId: string, conversationId: string, amountDh: number): Promise<boolean> {
  const rows = await db
    .selectFrom('messages')
    .select('body')
    .where('shop_id', '=', shopId)
    .where('conversation_id', '=', conversationId)
    .where((eb) => eb.or([eb('sender', '=', 'seller'), eb('relayed', '=', true)]))
    .where('body', 'is not', null)
    .orderBy('created_at', 'desc')
    .limit(6)
    .execute();
  return rows.some((r) => numbersIn(r.body ?? '').includes(amountDh));
}

export const negotiate = (deps: ToolDeps, state: TurnState) =>
  defineTool(
    state,
    'negotiate',
    "À appeler dès que la cliente demande un meilleur prix, une remise, un prix rond ou la livraison offerte. Le SERVEUR décide ce qu'on peut lui accorder (jamais toi) et te dit quoi répondre. Pour appliquer le prix que la VENDEUSE a donné par écrit dans la conversation, passe seller_agreed_total_dh.",
    z.object({
      items: itemsSchema,
      city_text: z.string().max(120).optional().describe("La ville de livraison, si la cliente l'a donnée"),
      asked_total_dh: z.number().positive().max(100_000).optional().describe('Le total que la cliente voudrait payer, si elle donne un chiffre'),
      asked_percent: z.number().min(0).max(100).optional().describe('La remise en pourcentage qu\'elle demande, si elle en donne un'),
      wants_free_delivery: z.boolean().optional().describe('Elle demande la livraison offerte'),
      seller_agreed_total_dh: z.number().positive().max(100_000).optional().describe('Le total que la vendeuse a accepté par écrit dans cette conversation'),
    }),
    async (input) => {
      const db = deps.database.db;
      const { shopId, conversationId } = state;
      const catalog = await deps.catalogs.catalogFor(db, shopId, state.today);
      const match = input.city_text ? await deps.delivery.resolveCity(db, shopId, input.city_text) : null;
      const city = match?.status === 'found' ? match.city : null;
      if (input.city_text && match && !(await cityWasGiven(deps, state, [input.city_text, ...(match.status === 'unknown' ? [] : [match.city.name, ...match.city.altNames])]))) return CITY_NOT_GIVEN;
      const settings = await db.selectFrom('shop_settings').select(['negotiation_max_percent', 'free_delivery_from_dh']).where('shop_id', '=', shopId).executeTakeFirstOrThrow();
      const conversation = await db.selectFrom('conversations').select(['concession_percent', 'negotiation_round']).where('id', '=', conversationId).where('shop_id', '=', shopId).executeTakeFirstOrThrow();
      const freeFrom = settings.free_delivery_from_dh === null ? null : Number(settings.free_delivery_from_dh);
      const refs = input.items.map((i) => ({ ref: asPricingRef(catalog, i.variant), quantity: i.quantity }));

      const standard = priceOrder(catalog, refs, city, { percent: 0, freeDeliveryFromDh: freeFrom });
      if (!standard.ok) return { ok: false, error: standard.error, ref: standard.ref, ...(standard.error === 'unknown_ref' ? { next: BAD_REF_HINT } : {}) };
      const goodsDh = standard.subtotalDh - standard.discountDh;
      // What she compares with: the total with delivery when the city is known, otherwise the goods.
      const referenceDh = standard.totalDh ?? goodsDh;
      const currentPercent = Number(conversation.concession_percent);
      const priced = (percent: number) => {
        const result = priceOrder(catalog, refs, city, { percent, freeDeliveryFromDh: freeFrom });
        return result.ok ? result : standard;
      };
      const save = async (percent: number) => {
        await db
          .updateTable('conversations')
          .set({ concession_percent: String(Math.max(currentPercent, percent)), negotiation_round: conversation.negotiation_round + 1 })
          .where('id', '=', conversationId)
          .where('shop_id', '=', shopId)
          .execute();
      };
      const offer = (percent: number) => {
        const p = priced(percent);
        return { offeredTotalDh: p.totalDh ?? p.subtotalDh - p.discountDh, offeredDiscountDh: p.concessionDh, freeDelivery: p.freeShipping };
      };

      // The seller already decided: apply her price, if she really wrote it.
      if (input.seller_agreed_total_dh !== undefined) {
        if (!(await sellerWrote(db, shopId, conversationId, input.seller_agreed_total_dh))) {
          return { ok: false, error: 'seller_price_not_found', next: "la vendeuse n'a pas écrit ce prix dans cette conversation : n'annonce aucun nouveau prix" };
        }
        const percent = ((referenceDh - input.seller_agreed_total_dh) / goodsDh) * 100;
        if (percent <= 0) return { ok: true, decision: 'hold', standardTotalDh: referenceDh, ...offer(currentPercent), next: 'le prix de la vendeuse est celui du catalogue : annonce-le' };
        if (percent > 50) return { ok: false, error: 'seller_price_too_low', next: 'ce prix est plus de moitié moins cher que le catalogue : demande confirmation à la vendeuse avec escalate' };
        const granted = round4(percent);
        await save(granted);
        return { ok: true, decision: 'seller_agreed', standardTotalDh: referenceDh, ...offer(granted), next: 'annonce ce total à la cliente (offeredTotalDh) : c\'est le prix accordé par la boutique' };
      }

      let askedPercent = input.asked_percent ?? null;
      if (askedPercent === null && input.asked_total_dh !== undefined && goodsDh > 0) askedPercent = Math.max(0, ((referenceDh - input.asked_total_dh) / goodsDh) * 100);
      if (input.wants_free_delivery && !standard.freeShipping) {
        if (freeFrom !== null && goodsDh < freeFrom) {
          await save(currentPercent);
          return {
            ok: true,
            decision: 'upsell',
            standardTotalDh: referenceDh,
            freeDeliveryFromDh: freeFrom,
            freeDeliveryMissingDh: Math.ceil(freeFrom - goodsDh),
            next: 'la livraison est offerte à partir de freeDeliveryFromDh : dis-lui combien il lui manque (freeDeliveryMissingDh) et propose une pièce de plus ; ne baisse pas le prix',
          };
        }
        if (standard.deliveryFeeDh !== null && goodsDh > 0) askedPercent = Math.max(askedPercent ?? 0, (standard.deliveryFeeDh / goodsDh) * 100);
      }

      const decision = decideConcession({ maxPercent: settings.negotiation_max_percent, currentPercent, round: conversation.negotiation_round, askedPercent });
      switch (decision.kind) {
        case 'firm':
          await save(currentPercent);
          return { ok: true, decision: 'firm', standardTotalDh: referenceDh, next: 'le prix est ferme : dis-le gentiment, en valorisant la qualité du produit, sa garantie si la fiche en donne une, le paiement à la livraison et l\'ouverture du colis ; ne propose aucune remise' };
        case 'resist':
          await save(currentPercent);
          return {
            ok: true,
            decision: 'resist',
            standardTotalDh: referenceDh,
            next: "NE BAISSE PAS ENCORE le prix : montre ce qu'il vaut (qualité du produit, garantie si la fiche en donne une, paiement à la livraison, ouverture du colis) et propose, s'ils existent, un pack ou une offre en cours qui lui fait gagner de l'argent ; garde ton chiffre et demande si elle le prend à ces conditions",
          };
        case 'hold':
          await save(currentPercent);
          return { ok: true, decision: 'hold', standardTotalDh: referenceDh, ...offer(decision.percent), next: "elle demande ce qu'elle a déjà : rappelle ce prix (offeredTotalDh) comme le meilleur que tu peux faire" };
        case 'concede': {
          await save(decision.percent);
          return {
            ok: true,
            decision: 'concede',
            atLimit: decision.atLimit,
            standardTotalDh: referenceDh,
            ...offer(decision.percent),
            next: decision.atLimit
              ? "annonce ce nouveau total (offeredTotalDh) comme ton dernier prix, \"c'est vraiment le maximum que je peux faire\", et demande si elle confirme ; ne descends plus"
              : 'annonce ce geste (offeredTotalDh) comme un effort que tu fais pour elle, à condition qu\'elle confirme ; une phrase, pas de remise supplémentaire',
          };
        }
        case 'ask_seller': {
          await save(currentPercent);
          const open = await db.selectFrom('escalations').select('id').where('shop_id', '=', shopId).where('conversation_id', '=', conversationId).where('status', '=', 'open').executeTakeFirst();
          const piece = standard.lines.map((l) => `${l.quantity} × ${l.name}`).join(', ');
          const asked = input.asked_total_dh !== undefined ? `${input.asked_total_dh} DH` : askedPercent !== null ? `−${Math.round(askedPercent)} %` : 'un meilleur prix';
          if (!open) {
            const result = await deps.escalations.escalate({
              shopId,
              conversationId,
              reason: 'unknown',
              question: (state.context.customerTexts.at(-1) ?? '[négociation]').slice(0, 1000),
              questionFr: `La cliente négocie : elle voudrait ${asked} pour ${piece}. Total au catalogue : ${referenceDh} DH. L'IA est déjà allée à ${offer(currentPercent).offeredTotalDh} DH (la limite fixée dans les réglages). Jusqu'où descendre ? Répondez avec le total à accorder (par exemple « ok ${Math.round(referenceDh * 0.88)} DH »).`,
            });
            state.escalation = { id: result.id, reason: 'unknown' };
          }
          return { ok: true, decision: 'ask_seller', standardTotalDh: referenceDh, ...offer(currentPercent), next: "tu as atteint ta limite : dis à la cliente que tu demandes à la patronne et que tu reviens vite (message d'attente, sans nouveau prix)" };
        }
      }
    },
  );
