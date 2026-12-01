import { AccionLog, EstadoIncidencia, Prisma, Rol } from '@prisma/client';
import { prisma } from '../../lib/prisma';
import { HttpError } from '../../utils/http-error';
import type { AuthUser } from '../../types/express';
import type { CrearIncidenciaInput, ListarIncidenciasQuery } from './incidencias.schemas';

/* -------------------------------------------------------------------------- */
/*                               Proyecciones                                 */
/* -------------------------------------------------------------------------- */

const usuarioResumenSelect = { id: true, nombre: true, email: true } as const;

const incidenciaSelect = {
  id: true,
  titulo: true,
  descripcion: true,
  prioridad: true,
  estado: true,
  diagnostico: true,
  createdAt: true,
  updatedAt: true,
  creadoPor: { select: usuarioResumenSelect },
  tecnicoAsignado: { select: usuarioResumenSelect },
} satisfies Prisma.IncidenciaSelect;

const logSelect = {
  id: true,
  accion: true,
  descripcion: true,
  estadoAnterior: true,
  estadoNuevo: true,
  createdAt: true,
  usuario: { select: { id: true, nombre: true, rol: true } },
} satisfies Prisma.IncidenciaLogSelect;

export type IncidenciaDto = Prisma.IncidenciaGetPayload<{ select: typeof incidenciaSelect }>;
export type IncidenciaLogDto = Prisma.IncidenciaLogGetPayload<{ select: typeof logSelect }>;

/* -------------------------------------------------------------------------- */
/*                         Reglas de acceso y estado                          */
/* -------------------------------------------------------------------------- */

/**
 * Alcance de datos por rol, aplicado directamente en la consulta SQL:
 * un USUARIO solo ve lo que creó, un TECNICO solo lo que tiene asignado
 * y el SUPERVISOR ve todo. Los registros con borrado lógico nunca se exponen.
 */
export function visibilidadPorRol(user: AuthUser): Prisma.IncidenciaWhereInput {
  const base: Prisma.IncidenciaWhereInput = { deletedAt: null };
  switch (user.rol) {
    case Rol.USUARIO:
      return { ...base, creadoPorId: user.id };
    case Rol.TECNICO:
      return { ...base, tecnicoAsignadoId: user.id };
    case Rol.SUPERVISOR:
      return base;
  }
}

/** Máquina de estados operativa: ABIERTA → EN_PROCESO → RESUELTA. */
const TRANSICIONES: Record<EstadoIncidencia, EstadoIncidencia[]> = {
  ABIERTA: [EstadoIncidencia.EN_PROCESO],
  EN_PROCESO: [EstadoIncidencia.RESUELTA],
  RESUELTA: [],
};

export function esTransicionValida(desde: EstadoIncidencia, hacia: EstadoIncidencia): boolean {
  return TRANSICIONES[desde].includes(hacia);
}

/** Busca una incidencia visible para el usuario; 404 si no existe, está eliminada o es ajena. */
async function obtenerVisible(id: string, user: AuthUser) {
  const incidencia = await prisma.incidencia.findFirst({
    where: { id, ...visibilidadPorRol(user) },
    select: { ...incidenciaSelect, tecnicoAsignadoId: true },
  });
  if (!incidencia) throw HttpError.notFound('Incidencia no encontrada');
  return incidencia;
}

/** Garantiza que la incidencia esté asignada al técnico autenticado. */
async function obtenerAsignadaATecnico(id: string, tecnico: AuthUser) {
  const incidencia = await obtenerVisible(id, tecnico);
  if (incidencia.tecnicoAsignadoId !== tecnico.id) {
    throw HttpError.notFound('Incidencia no encontrada');
  }
  return incidencia;
}

function sinCampoInterno<T extends { tecnicoAsignadoId?: string | null }>(obj: T): Omit<T, 'tecnicoAsignadoId'> {
  const { tecnicoAsignadoId: _omit, ...rest } = obj;
  return rest;
}

/* -------------------------------------------------------------------------- */
/*                                 Casos de uso                               */
/* -------------------------------------------------------------------------- */

export async function crear(input: CrearIncidenciaInput, user: AuthUser): Promise<IncidenciaDto> {
  return prisma.$transaction(async (tx) => {
    const incidencia = await tx.incidencia.create({
      data: { ...input, creadoPorId: user.id },
      select: incidenciaSelect,
    });
    await tx.incidenciaLog.create({
      data: {
        incidenciaId: incidencia.id,
        usuarioId: user.id,
        accion: AccionLog.CREACION,
        descripcion: `Incidencia creada con prioridad ${incidencia.prioridad}`,
        estadoNuevo: incidencia.estado,
      },
    });
    return incidencia;
  });
}

export async function listar(query: ListarIncidenciasQuery, user: AuthUser) {
  const where: Prisma.IncidenciaWhereInput = {
    ...visibilidadPorRol(user),
    ...(query.estado ? { estado: query.estado } : {}),
    ...(query.prioridad ? { prioridad: query.prioridad } : {}),
  };

  // Filtros de asignación solo tienen sentido en el tablero global.
  if (user.rol === Rol.SUPERVISOR) {
    if (query.sinAsignar) where.tecnicoAsignadoId = null;
    else if (query.tecnicoId) where.tecnicoAsignadoId = query.tecnicoId;
  }

  const [total, data] = await prisma.$transaction([
    prisma.incidencia.count({ where }),
    prisma.incidencia.findMany({
      where,
      select: incidenciaSelect,
      orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
      skip: (query.page - 1) * query.limit,
      take: query.limit,
    }),
  ]);

  return {
    data,
    meta: { page: query.page, limit: query.limit, total, totalPages: Math.ceil(total / query.limit) },
  };
}

export async function obtener(id: string, user: AuthUser): Promise<IncidenciaDto> {
  return sinCampoInterno(await obtenerVisible(id, user));
}

export async function listarLogs(id: string, user: AuthUser): Promise<IncidenciaLogDto[]> {
  await obtenerVisible(id, user);
  return prisma.incidenciaLog.findMany({
    where: { incidenciaId: id },
    select: logSelect,
    orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
  });
}

export async function comentar(id: string, comentario: string, user: AuthUser): Promise<IncidenciaLogDto> {
  await obtenerVisible(id, user);
  return prisma.incidenciaLog.create({
    data: { incidenciaId: id, usuarioId: user.id, accion: AccionLog.COMENTARIO, descripcion: comentario },
    select: logSelect,
  });
}

export async function cambiarEstado(
  id: string,
  nuevoEstado: EstadoIncidencia,
  tecnico: AuthUser,
): Promise<IncidenciaDto> {
  const actual = await obtenerAsignadaATecnico(id, tecnico);
  if (!esTransicionValida(actual.estado, nuevoEstado)) {
    throw HttpError.conflict(`Transición de estado no permitida: ${actual.estado} → ${nuevoEstado}`);
  }

  return prisma.$transaction(async (tx) => {
    // Actualización condicional: evita condiciones de carrera si otro proceso cambió el estado.
    const { count } = await tx.incidencia.updateMany({
      where: { id, estado: actual.estado, tecnicoAsignadoId: tecnico.id, deletedAt: null },
      data: { estado: nuevoEstado },
    });
    if (count === 0) throw HttpError.conflict('La incidencia fue modificada por otro usuario; recarga e intenta de nuevo');

    await tx.incidenciaLog.create({
      data: {
        incidenciaId: id,
        usuarioId: tecnico.id,
        accion: AccionLog.CAMBIO_ESTADO,
        descripcion: `Estado cambiado de ${actual.estado} a ${nuevoEstado}`,
        estadoAnterior: actual.estado,
        estadoNuevo: nuevoEstado,
      },
    });
    return tx.incidencia.findUniqueOrThrow({ where: { id }, select: incidenciaSelect });
  });
}

export async function registrarDiagnostico(id: string, diagnostico: string, tecnico: AuthUser): Promise<IncidenciaDto> {
  await obtenerAsignadaATecnico(id, tecnico);

  return prisma.$transaction(async (tx) => {
    const incidencia = await tx.incidencia.update({
      where: { id },
      data: { diagnostico },
      select: incidenciaSelect,
    });
    await tx.incidenciaLog.create({
      data: { incidenciaId: id, usuarioId: tecnico.id, accion: AccionLog.DIAGNOSTICO, descripcion: diagnostico },
    });
    return incidencia;
  });
}

export async function asignar(id: string, tecnicoId: string, supervisor: AuthUser): Promise<IncidenciaDto> {
  const incidencia = await obtenerVisible(id, supervisor);

  const tecnico = await prisma.usuario.findFirst({
    where: { id: tecnicoId, deletedAt: null },
    select: { id: true, nombre: true, rol: true },
  });
  if (!tecnico) throw HttpError.notFound('Técnico no encontrado');
  if (tecnico.rol !== Rol.TECNICO) {
    throw HttpError.badRequest('El usuario indicado no tiene rol TECNICO', [
      { path: 'tecnicoId', message: 'Debe corresponder a un técnico activo' },
    ]);
  }
  if (incidencia.estado === EstadoIncidencia.RESUELTA) {
    throw HttpError.conflict('No se puede reasignar una incidencia resuelta');
  }
  if (incidencia.tecnicoAsignadoId === tecnico.id) {
    throw HttpError.conflict('La incidencia ya está asignada a ese técnico');
  }

  const anterior = incidencia.tecnicoAsignado;
  const accion = anterior ? AccionLog.TRANSFERENCIA : AccionLog.ASIGNACION;
  const descripcion = anterior
    ? `Transferida de ${anterior.nombre} a ${tecnico.nombre}`
    : `Asignada a ${tecnico.nombre}`;

  return prisma.$transaction(async (tx) => {
    const { count } = await tx.incidencia.updateMany({
      where: { id, deletedAt: null, tecnicoAsignadoId: incidencia.tecnicoAsignadoId },
      data: { tecnicoAsignadoId: tecnico.id },
    });
    if (count === 0) throw HttpError.conflict('La incidencia fue modificada por otro usuario; recarga e intenta de nuevo');

    await tx.incidenciaLog.create({
      data: { incidenciaId: id, usuarioId: supervisor.id, accion, descripcion },
    });
    return tx.incidencia.findUniqueOrThrow({ where: { id }, select: incidenciaSelect });
  });
}

export async function eliminar(id: string, supervisor: AuthUser): Promise<{ id: string; deletedAt: Date }> {
  await obtenerVisible(id, supervisor);
  const deletedAt = new Date();

  await prisma.$transaction(async (tx) => {
    const { count } = await tx.incidencia.updateMany({
      where: { id, deletedAt: null },
      data: { deletedAt },
    });
    if (count === 0) throw HttpError.notFound('Incidencia no encontrada');

    await tx.incidenciaLog.create({
      data: {
        incidenciaId: id,
        usuarioId: supervisor.id,
        accion: AccionLog.ELIMINACION,
        descripcion: 'Incidencia eliminada (borrado lógico)',
      },
    });
  });

  return { id, deletedAt };
}

export async function estadisticas() {
  const where: Prisma.IncidenciaWhereInput = { deletedAt: null };
  const [porEstadoRaw, total, sinAsignar] = await prisma.$transaction([
    prisma.incidencia.groupBy({ by: ['estado'], where, _count: { _all: true }, orderBy: { estado: 'asc' } }),
    prisma.incidencia.count({ where }),
    prisma.incidencia.count({ where: { ...where, tecnicoAsignadoId: null } }),
  ]);

  const porEstado: Record<EstadoIncidencia, number> = { ABIERTA: 0, EN_PROCESO: 0, RESUELTA: 0 };
  for (const fila of porEstadoRaw) {
    const count = fila._count;
    porEstado[fila.estado] = typeof count === 'object' && count ? (count._all ?? 0) : 0;
  }
  return { total, sinAsignar, porEstado };
}
