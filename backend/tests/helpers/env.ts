import { existsSync } from 'node:fs';
import path from 'node:path';

/**
 * Prepara las variables de entorno de las pruebas: usa SIEMPRE la base de datos
 * de pruebas (TEST_DATABASE_URL) para no tocar los datos de desarrollo.
 */
export function loadTestEnv(): void {
  const envFile = path.resolve(__dirname, '..', '.env');
  if (existsSync(envFile)) process.loadEnvFile(envFile);

  process.env.NODE_ENV = 'test';
  process.env.DATABASE_URL =
    process.env.TEST_DATABASE_URL ?? 'postgresql://incidencias:incidencias@localhost:5432/incidencias_test?schema=public';
  process.env.JWT_SECRET ??= 'secreto-exclusivo-para-pruebas-automatizadas-0123456789';
  process.env.BCRYPT_SALT_ROUNDS ??= '4';
  process.env.SEED_PASSWORD = 'LocalDev_Incidencias_2026!';
}
