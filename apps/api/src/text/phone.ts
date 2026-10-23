/**
 * A Moroccan number as a customer writes it (`06 61 24 88 10`, `+212 661-248810`, `00212661248810`, `212661248810`),
 * in E.164 (`+212661248810`), or null when it is not a Moroccan mobile (06/07) or landline (05) number.
 */
export function normalizeMoroccanPhone(value: string): string | null {
  const digits = value.replace(/[\s.\-()]/g, '');
  const national = /^(?:\+212|00212|212)(\d{9})$/.exec(digits)?.[1] ?? /^0(\d{9})$/.exec(digits)?.[1];
  if (!national || !/^[5-7]/.test(national)) return null;
  return `+212${national}`;
}
