import { validateEnv } from './env.validation';

describe('validateEnv', () => {
  it('acepta una configuración mínima y aplica PORT por defecto', () => {
    const env = validateEnv({ DATABASE_URL: 'postgresql://x:y@localhost:5432/db' });
    expect(env.DATABASE_URL).toContain('postgresql://');
    expect(env.PORT).toBe(3000);
    expect(env.NODE_ENV).toBe('development');
  });

  it('acepta PORT y NODE_ENV explícitos', () => {
    const env = validateEnv({
      DATABASE_URL: 'postgresql://x:y@localhost:5432/db',
      PORT: '4000',
      NODE_ENV: 'test',
    });
    expect(env.PORT).toBe(4000);
    expect(env.NODE_ENV).toBe('test');
  });

  it('rechaza si falta DATABASE_URL', () => {
    expect(() => validateEnv({})).toThrow(/DATABASE_URL/);
  });

  it('rechaza un PORT fuera de rango', () => {
    expect(() =>
      validateEnv({
        DATABASE_URL: 'postgresql://x:y@localhost:5432/db',
        PORT: '70000',
      }),
    ).toThrow(/PORT/);
  });
});
