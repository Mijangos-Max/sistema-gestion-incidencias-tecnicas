import { Router, type Request, type Response } from 'express';
import { EstadoIncidencia, Rol } from '@prisma/client';
import { authenticate, authorize } from '../../middlewares/auth';
import { prisma } from '../../lib/prisma';

export const usuariosRouter = Router();

/** Técnicos activos con su carga de trabajo (para asignar/transferir desde el tablero). */
usuariosRouter.get('/tecnicos', authenticate, authorize(Rol.SUPERVISOR), async (_req: Request, res: Response) => {
  const tecnicos = await prisma.usuario.findMany({
    where: { rol: Rol.TECNICO, deletedAt: null },
    orderBy: { nombre: 'asc' },
    select: {
      id: true,
      nombre: true,
      email: true,
      _count: {
        select: {
          incidenciasAsignadas: { where: { deletedAt: null, estado: { not: EstadoIncidencia.RESUELTA } } },
        },
      },
    },
  });

  res.status(200).json({
    data: tecnicos.map(({ _count, ...t }) => ({ ...t, incidenciasActivas: _count.incidenciasAsignadas })),
  });
});
