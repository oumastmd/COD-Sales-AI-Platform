interface RecapLike {
  lines?: { label: string; amount: string }[];
  total?: string;
  address?: string;
  question?: string;
  note?: string;
}

/**
 * The order summary as WhatsApp text, in darija and Arabic letters (the labels are fixed; the names come from the shop) (WhatsApp has no « summary » message: the app shows a card, the customer reads this).
 * Everything comes from the payload the server wrote; nothing is added by the AI except the closing question.
 */
export function formatRecap(payload: RecapLike): string {
  const lines = (payload.lines ?? []).map((line) => `• ${line.label} : ${line.amount}`);
  return [
    'ملخص الطلب ديالكم :',
    ...lines,
    `المجموع : ${payload.total ?? ''}`,
    payload.address ? `التوصيل ل : ${payload.address}` : '',
    payload.note ?? '',
    '',
    payload.question ?? '',
  ]
    .filter((line, index, all) => line !== '' || (index > 0 && all[index - 1] !== ''))
    .join('\n')
    .trim();
}
