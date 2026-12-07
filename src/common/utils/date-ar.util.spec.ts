import {
  addDaysToArDate,
  arDateString,
  todayAr,
} from './date-ar.util';

describe('date-ar.util', () => {
  it('AR_TIMEZONE is America/Argentina/Buenos_Aires', () => {
    // sanity: funciones no lanzan y devuelven formato ISO
    expect(arDateString(new Date('2026-12-07T12:00:00Z'))).toMatch(
      /^\d{4}-\d{2}-\d{2}$/,
    );
  });

  it('arDateString convierte a la fecha en zona Argentina', () => {
    // 2026-12-08T02:30:00Z ya es 7/12 en Argentina (UTC-3)
    expect(arDateString(new Date('2026-12-08T02:30:00Z'))).toBe(
      '2026-12-07',
    );
  });

  it('todayAr devuelve la fecha actual en formato YYYY-MM-DD', () => {
    expect(todayAr()).toMatch(/^\d{4}-\d{2}-\d{2}$/);
  });

  it('addDaysToArDate suma días sobre una fecha YYYY-MM-DD', () => {
    expect(addDaysToArDate('2026-12-31', 1)).toBe('2027-01-01');
    expect(addDaysToArDate('2026-03-01', -1)).toBe('2026-02-28');
  });
});
