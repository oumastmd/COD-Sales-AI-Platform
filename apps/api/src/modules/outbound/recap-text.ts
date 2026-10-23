interface RecapLike {
  lines?: { label: string; amount: string }[];
  total?: string;
  address?: string;
  question?: string;
  note?: string;
}

/**
 * The order summary as WhatsApp text (WhatsApp has no « summary » message: the app shows a card, the customer reads this).
 * Everything comes from the payload the server wrote; nothing is added by the AI except the closing question.
 */
export function formatRecap(payload: RecapLike): string {
  const lines = (payload.lines ?? []).map((line) => `• ${line.label} : ${line.amount}`);
  return [
    'Récapitulatif de votre commande :',
    ...lines,
    `Total : ${payload.total ?? ''}`,
    payload.address ? `Livraison à : ${payload.address}` : '',
    payload.note ?? '',
    '',
    payload.question ?? '',
  ]
    .filter((line, index, all) => line !== '' || (index > 0 && all[index - 1] !== ''))
    .join('\n')
    .trim();
}
