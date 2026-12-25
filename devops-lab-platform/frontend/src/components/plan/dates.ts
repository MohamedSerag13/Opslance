/** Calendar days are "YYYY-MM-DD" strings. The arithmetic runs in UTC, so a clock change never adds or drops a day. */
const DAY_MS = 86_400_000;
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const DAY_TEXT = new Intl.DateTimeFormat('en-GB', { weekday: 'long', day: 'numeric', month: 'long', timeZone: 'UTC' });

const utc = (iso: string) => Date.parse(`${iso}T00:00:00Z`);
const pad = (n: number) => String(n).padStart(2, '0');

/** The learner's own calendar day. toISOString would give the UTC day: still yesterday at 00:30 in Cairo. */
export const localDate = (d = new Date()) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;

export const addDays = (iso: string, days: number) => new Date(utc(iso) + days * DAY_MS).toISOString().slice(0, 10);

export const daysBetween = (from: string, to: string) => Math.round((utc(to) - utc(from)) / DAY_MS);

/** Friday 25 December */
export const dayText = (iso: string) => DAY_TEXT.format(utc(iso)).replace(',', '');

/** 3 h, 45 min, 3 h 15 min */
export const duration = (minutes: number) =>
  [Math.floor(minutes / 60) && `${Math.floor(minutes / 60)} h`, minutes % 60 && `${minutes % 60} min`].filter(Boolean).join(' ');

export const plural = (n: number, word: string) => `${n} ${word}${Math.abs(n) === 1 ? '' : 's'}`;

/** The older courses label a day with its date, "Fri Oct 30". Null when the label is a topic. */
export function labelDate(label: string): { month: number; day: number } | null {
  const [, name, day] = label.match(/\b([A-Z][a-z]{2}) (\d{1,2})\b/) ?? [];
  const month = MONTHS.indexOf(name);
  return month < 0 ? null : { month, day: Number(day) };
}
