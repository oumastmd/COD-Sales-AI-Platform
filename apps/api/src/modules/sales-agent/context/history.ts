import type { ModelMessage } from 'ai';
import type { MessageKind, MessageSender } from '../../../database/types.js';

/** A stored message, as much of it as the prompt needs. */
export interface HistoryMessage {
  seq: string;
  kind: MessageKind;
  sender: MessageSender;
  body: string | null;
  transcript: string | null;
  productName: string | null;
  /** For a photo sent by the AI: the label of the variant (`Doré · 54`). */
  variantLabel: string | null;
  payload: Record<string, unknown>;
}

/** What a message looks like to the model. Voice notes count by their transcript; what the model cannot see is named. */
export function messageText(message: HistoryMessage): string | null {
  switch (message.kind) {
    case 'text': {
      // A tap on a button or a list row: its title is the text, its id says what she picked.
      const reply = message.payload.reply as { id?: string } | undefined;
      return reply?.id ? `${message.body ?? ''} [bouton choisi : ${reply.id}]` : message.body;
    }
    case 'choices': {
      const choices = message.payload.choices as { items?: { id: string; title: string }[] } | undefined;
      return `[Menu cliquable envoyé : ${message.body ?? ''} — choix : ${(choices?.items ?? []).map((i) => `${i.title} (${i.id})`).join(', ')}]`;
    }
    case 'voice':
      if (message.transcript && message.payload.transcript_uncertain) {
        return `[Vocal peu clair, la transcription est incertaine : « ${message.transcript} ». Ne devine pas ce qu'elle a dit : demande-lui gentiment de répéter ou d'écrire]`;
      }
      return message.transcript ? `[Vocal] ${message.transcript}` : "[Vocal que tu n'as pas pu écouter : ne devine pas ce qu'elle a dit, demande-lui gentiment de répéter ou d'écrire]";
    case 'image':
      if (message.sender === 'ai') return `[Photo envoyée : ${message.productName ?? 'produit'}${message.variantLabel ? ` · ${message.variantLabel}` : ''}]`;
      return `[Photo envoyée par la cliente, que tu ne peux pas voir]${message.body ? ` Légende : ${message.body}` : ''}`;
    case 'video':
      return message.sender === 'ai' ? '[Vidéo envoyée]' : `[Vidéo envoyée par la cliente, que tu ne peux pas voir]${message.body ? ` Légende : ${message.body}` : ''}`;
    case 'location':
      return '[Localisation envoyée par la cliente]';
    case 'unsupported':
      return '[Message d\'un type que tu ne peux pas lire]';
    case 'recap': {
      const recap = message.payload as { lines?: { label: string; amount: string }[]; total?: string; address?: string };
      const lines = (recap.lines ?? []).map((l) => `${l.label} ${l.amount}`).join(' ; ');
      return `[Récapitulatif envoyé : ${lines} ; total ${recap.total ?? '?'} ; ${recap.address ?? ''}]`;
    }
    case 'system':
      return null;
  }
}

/**
 * The last messages, oldest first, as chat turns: the customer is « user », the shop (AI or seller) is « assistant ».
 * Keeps at least `limit` messages, and every message of the customer's latest burst (the ones to answer) even if there are more.
 */
export function toModelMessages(messages: HistoryMessage[], limit = 10): ModelMessage[] {
  const readable = messages.filter((m) => messageText(m) !== null);
  let burst = 0;
  while (burst < readable.length && readable[readable.length - 1 - burst]?.sender === 'customer') burst++;
  const kept = readable.slice(-Math.max(limit, burst));
  return kept.map((m) => {
    const text = messageText(m) as string;
    return m.sender === 'customer' ? { role: 'user', content: text } : { role: 'assistant', content: m.sender === 'seller' ? `(écrit par la vendeuse) ${text}` : text };
  });
}
