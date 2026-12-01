import { Router } from 'express';
import { prisma } from '../../lib/prisma';

export const healthRouter = Router();

/** Health check usado por Docker y Railway: verifica también la conexión a PostgreSQL. */
healthRouter.get('/', async (_req, res) => {
  const base = { uptime: Math.round(process.uptime() * 10) / 10, timestamp: new Date().toISOString() };
  try {
    await prisma.$queryRaw`SELECT 1`;
    res.status(200).json({ status: 'ok', database: 'up', ...base });
  } catch {
    res.status(503).json({ status: 'error', database: 'down', ...base });
  }
});
