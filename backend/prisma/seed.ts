/**
 * Seeder idempotente: puede ejecutarse en cada despliegue sin duplicar datos.
 * - Usuarios: upsert por email (no sobrescribe contraseñas existentes).
 * - Incidencias de ejemplo: IDs fijos; solo se crean si no existen, junto con su bitácora.
 */
import { AccionLog, EstadoIncidencia, PrismaClient, Prioridad, Rol } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

const SEED_PASSWORD = process.env.SEED_PASSWORD ?? 'Password123!';
const SALT_ROUNDS = Number(process.env.BCRYPT_SALT_ROUNDS ?? 10);

const USUARIOS = [
  { key: 'supervisor', nombre: 'Sofía Supervisora', email: 'supervisor@incidencias.dev', rol: Rol.SUPERVISOR },
  { key: 'tecnico1', nombre: 'Tomás Técnico', email: 'tecnico1@incidencias.dev', rol: Rol.TECNICO },
  { key: 'tecnico2', nombre: 'Teresa Técnica', email: 'tecnico2@incidencias.dev', rol: Rol.TECNICO },
  { key: 'usuario1', nombre: 'Ana Usuaria', email: 'usuario1@incidencias.dev', rol: Rol.USUARIO },
  { key: 'usuario2', nombre: 'Luis Usuario', email: 'usuario2@incidencias.dev', rol: Rol.USUARIO },
] as const;

type UserKey = (typeof USUARIOS)[number]['key'];

interface SeedLog {
  accion: AccionLog;
  por: UserKey;
  descripcion: string;
  estadoAnterior?: EstadoIncidencia;
  estadoNuevo?: EstadoIncidencia;
}

interface SeedIncidencia {
  id: string;
  titulo: string;
  descripcion: string;
  prioridad: Prioridad;
  estado: EstadoIncidencia;
  creadoPor: UserKey;
  tecnico?: UserKey;
  diagnostico?: string;
  logs: SeedLog[];
}

const INCIDENCIAS: SeedIncidencia[] = [
  {
    id: '00000000-0000-4000-8000-000000000001',
    titulo: 'Impresora de contabilidad no imprime',
    descripcion: 'La impresora HP del área de contabilidad muestra error de atasco aunque no hay papel atorado.',
    prioridad: Prioridad.ALTA,
    estado: EstadoIncidencia.EN_PROCESO,
    creadoPor: 'usuario1',
    tecnico: 'tecnico1',
    diagnostico: 'Sensor de papel sucio; se programa limpieza y reemplazo del rodillo de alimentación.',
    logs: [
      { accion: AccionLog.CREACION, por: 'usuario1', descripcion: 'Incidencia creada con prioridad ALTA', estadoNuevo: EstadoIncidencia.ABIERTA },
      { accion: AccionLog.ASIGNACION, por: 'supervisor', descripcion: 'Asignada a Tomás Técnico' },
      {
        accion: AccionLog.CAMBIO_ESTADO,
        por: 'tecnico1',
        descripcion: 'Estado cambiado de ABIERTA a EN_PROCESO',
        estadoAnterior: EstadoIncidencia.ABIERTA,
        estadoNuevo: EstadoIncidencia.EN_PROCESO,
      },
      { accion: AccionLog.DIAGNOSTICO, por: 'tecnico1', descripcion: 'Sensor de papel sucio; se programa limpieza y reemplazo del rodillo de alimentación.' },
      { accion: AccionLog.COMENTARIO, por: 'usuario1', descripcion: 'Gracias, la necesitamos antes del cierre de mes.' },
    ],
  },
  {
    id: '00000000-0000-4000-8000-000000000002',
    titulo: 'Sin acceso a la VPN corporativa',
    descripcion: 'Desde ayer el cliente VPN rechaza mis credenciales y no puedo trabajar en remoto.',
    prioridad: Prioridad.CRITICA,
    estado: EstadoIncidencia.ABIERTA,
    creadoPor: 'usuario1',
    logs: [{ accion: AccionLog.CREACION, por: 'usuario1', descripcion: 'Incidencia creada con prioridad CRITICA', estadoNuevo: EstadoIncidencia.ABIERTA }],
  },
  {
    id: '00000000-0000-4000-8000-000000000003',
    titulo: 'Monitor parpadea constantemente',
    descripcion: 'El monitor secundario del puesto 14 parpadea cada pocos segundos al conectarlo por HDMI.',
    prioridad: Prioridad.MEDIA,
    estado: EstadoIncidencia.ABIERTA,
    creadoPor: 'usuario2',
    tecnico: 'tecnico2',
    logs: [
      { accion: AccionLog.CREACION, por: 'usuario2', descripcion: 'Incidencia creada con prioridad MEDIA', estadoNuevo: EstadoIncidencia.ABIERTA },
      { accion: AccionLog.ASIGNACION, por: 'supervisor', descripcion: 'Asignada a Teresa Técnica' },
    ],
  },
  {
    id: '00000000-0000-4000-8000-000000000004',
    titulo: 'Reinstalación de paquete de ofimática',
    descripcion: 'La suite de ofimática se cierra al abrir hojas de cálculo grandes; solicito reinstalación.',
    prioridad: Prioridad.BAJA,
    estado: EstadoIncidencia.RESUELTA,
    creadoPor: 'usuario2',
    tecnico: 'tecnico1',
    diagnostico: 'Complemento corrupto. Se reinstaló la suite y se actualizó a la última versión.',
    logs: [
      { accion: AccionLog.CREACION, por: 'usuario2', descripcion: 'Incidencia creada con prioridad BAJA', estadoNuevo: EstadoIncidencia.ABIERTA },
      { accion: AccionLog.ASIGNACION, por: 'supervisor', descripcion: 'Asignada a Teresa Técnica' },
      { accion: AccionLog.TRANSFERENCIA, por: 'supervisor', descripcion: 'Transferida de Teresa Técnica a Tomás Técnico' },
      {
        accion: AccionLog.CAMBIO_ESTADO,
        por: 'tecnico1',
        descripcion: 'Estado cambiado de ABIERTA a EN_PROCESO',
        estadoAnterior: EstadoIncidencia.ABIERTA,
        estadoNuevo: EstadoIncidencia.EN_PROCESO,
      },
      { accion: AccionLog.DIAGNOSTICO, por: 'tecnico1', descripcion: 'Complemento corrupto. Se reinstaló la suite y se actualizó a la última versión.' },
      {
        accion: AccionLog.CAMBIO_ESTADO,
        por: 'tecnico1',
        descripcion: 'Estado cambiado de EN_PROCESO a RESUELTA',
        estadoAnterior: EstadoIncidencia.EN_PROCESO,
        estadoNuevo: EstadoIncidencia.RESUELTA,
      },
    ],
  },
  {
    id: '00000000-0000-4000-8000-000000000005',
    titulo: 'Teclado con teclas que no responden',
    descripcion: 'Las teclas Enter y barra espaciadora del teclado inalámbrico fallan de forma intermitente.',
    prioridad: Prioridad.BAJA,
    estado: EstadoIncidencia.ABIERTA,
    creadoPor: 'usuario1',
    logs: [{ accion: AccionLog.CREACION, por: 'usuario1', descripcion: 'Incidencia creada con prioridad BAJA', estadoNuevo: EstadoIncidencia.ABIERTA }],
  },
];

async function main(): Promise<void> {
  const passwordHash = await bcrypt.hash(SEED_PASSWORD, SALT_ROUNDS);
  const ids = {} as Record<UserKey, string>;

  for (const u of USUARIOS) {
    const usuario = await prisma.usuario.upsert({
      where: { email: u.email },
      update: { nombre: u.nombre, rol: u.rol, deletedAt: null },
      create: { nombre: u.nombre, email: u.email, rol: u.rol, passwordHash },
    });
    ids[u.key] = usuario.id;
  }

  let creadas = 0;
  for (const inc of INCIDENCIAS) {
    const existe = await prisma.incidencia.findUnique({ where: { id: inc.id }, select: { id: true } });
    if (existe) continue;

    // Marcas de tiempo escalonadas para que la bitácora tenga un orden cronológico realista.
    const inicio = Date.now() - inc.logs.length * 60 * 60 * 1000;

    await prisma.$transaction(async (tx) => {
      await tx.incidencia.create({
        data: {
          id: inc.id,
          titulo: inc.titulo,
          descripcion: inc.descripcion,
          prioridad: inc.prioridad,
          estado: inc.estado,
          diagnostico: inc.diagnostico ?? null,
          creadoPorId: ids[inc.creadoPor],
          tecnicoAsignadoId: inc.tecnico ? ids[inc.tecnico] : null,
          createdAt: new Date(inicio),
        },
      });
      await tx.incidenciaLog.createMany({
        data: inc.logs.map((log, i) => ({
          incidenciaId: inc.id,
          usuarioId: ids[log.por],
          accion: log.accion,
          descripcion: log.descripcion,
          estadoAnterior: log.estadoAnterior ?? null,
          estadoNuevo: log.estadoNuevo ?? null,
          createdAt: new Date(inicio + i * 60 * 60 * 1000),
        })),
      });
    });
    creadas++;
  }

  // eslint-disable-next-line no-console
  console.log(`Seed completado: ${USUARIOS.length} usuarios asegurados, ${creadas} incidencias nuevas.`);
}

main()
  .catch((err) => {
    // eslint-disable-next-line no-console
    console.error('Error en el seed:', err);
    process.exitCode = 1;
  })
  .finally(() => prisma.$disconnect());
