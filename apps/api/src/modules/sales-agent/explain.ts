import { pricesIn } from './checks/amounts.js';
import type { TurnDraft } from './sales-agent.service.js';

type Output = Record<string, unknown>;

const KIND: Record<string, string> = { complaint: 'réclamation', exchange: 'échange', return: 'retour' };

/**
 * « Pourquoi cette réponse ? »: the lines the seller reads under an AI message, from what really happened in the turn (the
 * tools called and what the server answered), never from what the model says about itself.
 */
export function whyLines(draft: TurnDraft): string[] {
  const lines: string[] = [];
  const products = new Set<string>();
  for (const call of draft.state.calls) {
    const out = call.output as Output;
    if (out.ok === false) continue;
    switch (call.name) {
      case 'check_stock': {
        if (typeof out.product === 'string') products.add(out.product);
        const size = out.size ? ` · taille ${out.size}` : '';
        lines.push(`Stock vérifié : ${out.product} · ${out.finish}${size} (${out.inStock ? `${out.stock} en stock` : 'rupture'})`);
        break;
      }
      case 'get_delivery_fee':
        lines.push(out.status === 'found' ? `Livraison ${out.city} : ${out.feeDh} DH · ${out.deliveryHours} h (tableau des villes)` : 'Ville absente du tableau ou non desservie : question posée à la vendeuse');
        break;
      case 'compute_total':
        if (typeof out.totalDh === 'number') lines.push(`Total calculé par le serveur : ${out.totalDh} DH`);
        if (typeof out.offer === 'string') lines.push(`Offre appliquée : ${out.offer}`);
        for (const line of (out.lines as { name?: string }[] | undefined) ?? []) if (line.name) products.add(line.name);
        break;
      case 'send_media':
        lines.push(draft.state.media.find((m) => m.kind === 'video') && !draft.state.media.find((m) => m.kind === 'photo') ? 'Vidéo réelle du bijou envoyée' : 'Photo réelle de la variante envoyée');
        break;
      case 'upsert_order_draft': {
        const order = out.order as { number?: number } | undefined;
        const missing = (out.missing as string[] | undefined) ?? [];
        lines.push(`Commande #${order?.number} mise à jour${missing.length > 0 ? ` (il manque : ${missing.join(', ')})` : ' (complète)'}`);
        if ((out.problems as string[] | undefined)?.some((p) => p.startsWith('invalid_phone'))) lines.push('Numéro de téléphone refusé : non valide');
        break;
      }
      case 'request_confirmation':
        lines.push('Récapitulatif écrit par le serveur');
        break;
      case 'confirm_order':
        lines.push(`Commande #${out.orderNumber} envoyée à la vendeuse (À valider)`);
        break;
      case 'escalate':
        lines.push('Question posée à la vendeuse');
        break;
      case 'handoff_to_human':
        lines.push('Passé à la vendeuse');
        break;
    }
  }
  if (draft.check.result !== 'blocked') for (const learned of draft.context.learnedAnswers) lines.push(`Réponse apprise utilisée : « ${learned.question.slice(0, 120)} »`);
  const ad = draft.context.ad;
  if (ad?.productName && products.has(ad.productName)) lines.push(`Pub d'origine : ${ad.name}`);
  if (draft.check.result === 'retried') lines.push('Réponse corrigée après le contrôle avant envoi');
  if (draft.check.result !== 'blocked' && pricesIn(draft.text).length > 0) lines.push('Montants vérifiés : catalogue et tableau des villes');
  if (draft.check.result === 'blocked') lines.push(`Réponse bloquée par le contrôle : ${draft.check.failures.map((f) => f.detail).join(' ; ')}`.slice(0, 300));
  return [...new Set(lines)].slice(0, 20);
}
