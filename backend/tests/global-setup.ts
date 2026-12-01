import { execSync } from 'node:child_process';
import path from 'node:path';
import { loadTestEnv } from './helpers/env';

/**
 * Se ejecuta una vez antes de toda la suite: aplica migraciones sobre la BD de pruebas,
 * la vacía y carga los seeders para partir de un estado conocido y reproducible.
 */
export default async function globalSetup(): Promise<void> {
  loadTestEnv();
  const cwd = path.resolve(__dirname, '..');
  const opts = { cwd, stdio: 'inherit' as const, env: process.env };

  execSync('npx prisma migrate deploy', opts);

  const { PrismaClient } = await import('@prisma/client');
  const prisma = new PrismaClient();
  await prisma.$executeRawUnsafe('TRUNCATE TABLE incidencia_logs, incidencias, usuarios RESTART IDENTITY CASCADE');
  await prisma.$disconnect();

  execSync('npx tsx prisma/seed.ts', opts);
}
