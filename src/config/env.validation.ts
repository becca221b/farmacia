export interface EnvConfig {
  DATABASE_URL: string;
  PORT: number;
  NODE_ENV: string;
  OBSERVE_APP_KEY?: string;
  OBSERVE_APP_SECRET?: string;
}

export function validateEnv(
  config: Record<string, unknown>,
): EnvConfig {
  const errors: string[] = [];

  const databaseUrl = config['DATABASE_URL'];
  if (typeof databaseUrl !== 'string' || databaseUrl.length === 0) {
    errors.push('DATABASE_URL es obligatoria');
  }

  const rawPort = config['PORT'];
  const port = rawPort === undefined ? 3000 : Number(rawPort);
  if (!Number.isInteger(port) || port <= 0 || port > 65535) {
    errors.push('PORT debe ser un entero entre 1 y 65535');
  }

  if (errors.length > 0) {
    throw new Error(
      `Configuración de entorno inválida:\n- ${errors.join('\n- ')}`,
    );
  }

  return {
    DATABASE_URL: databaseUrl as string,
    PORT: port,
    NODE_ENV:
      typeof config['NODE_ENV'] === 'string'
        ? config['NODE_ENV']
        : 'development',
    OBSERVE_APP_KEY: config['OBSERVE_APP_KEY'] as string | undefined,
    OBSERVE_APP_SECRET: config['OBSERVE_APP_SECRET'] as string | undefined,
  };
}
