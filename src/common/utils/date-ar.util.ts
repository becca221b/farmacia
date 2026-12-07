export const AR_TIMEZONE = 'America/Argentina/Buenos_Aires';

const dateFormatter = new Intl.DateTimeFormat('en-US', {
  timeZone: AR_TIMEZONE,
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
});

export function arDateString(date: Date = new Date()): string {
  const parts = dateFormatter.formatToParts(date);
  const get = (type: string) =>
    parts.find((p) => p.type === type)?.value ?? '';
  return `${get('year')}-${get('month')}-${get('day')}`;
}

export function todayAr(): string {
  return arDateString(new Date());
}

export function addDaysToArDate(dateStr: string, days: number): string {
  const [year, month, day] = dateStr.split('-').map(Number);
  const date = new Date(Date.UTC(year, month - 1, day));
  date.setUTCDate(date.getUTCDate() + days);
  return date.toISOString().slice(0, 10);
}
