/** The shop's local time, from a UTC instant and an IANA time zone (`Africa/Casablanca`). */
export interface LocalClock {
  /** `2026-10-23`: decides which offers run today. */
  date: string;
  /** `14:05`. */
  time: string;
  /** `vendredi 23 octobre 2026, 14:05`. */
  label: string;
}

export function localClock(at: Date, timeZone: string): LocalClock {
  const part = (options: Intl.DateTimeFormatOptions) => new Intl.DateTimeFormat('en-CA', { timeZone, ...options }).format(at);
  const date = part({ year: 'numeric', month: '2-digit', day: '2-digit' });
  const time = new Intl.DateTimeFormat('fr-FR', { timeZone, hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).format(at);
  const day = new Intl.DateTimeFormat('fr-FR', { timeZone, weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(at);
  return { date, time, label: `${day}, ${time}` };
}

/** Is `time` (`HH:MM`) inside the quiet hours `[start, end)`? The window may cross midnight (23:00 → 08:00). */
export function isQuietTime(time: string, start: string, end: string): boolean {
  const minutes = (value: string): number => {
    const [hours = '0', mins = '0'] = value.split(':');
    return Number(hours) * 60 + Number(mins);
  };
  const now = minutes(time);
  const from = minutes(start);
  const to = minutes(end);
  if (from === to) return false;
  return from < to ? now >= from && now < to : now >= from || now < to;
}
