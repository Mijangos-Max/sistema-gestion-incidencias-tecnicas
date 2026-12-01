import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import request from 'supertest';
import { AccionLog, EstadoIncidencia, Prioridad } from '@prisma/client';
import { prisma } from '../src/lib/prisma';
import { app, loginComo, type Sesion } from './helpers/api';

// Incidencias base cargadas por el seeder en global-setup
const INC_U1_T1_EN_PROCESO = '00000000-0000-4000-8000-000000000001';
const INC_U1_SIN_ASIGNAR = '00000000-0000-4000-8000-000000000002';
const INC_U2_T2_ABIERTA = '00000000-0000-4000-8000-000000000003';
const INC_U2_T1_RESUELTA = '00000000-0000-4000-8000-000000000004';

let usuario1: Sesion;
let usuario2: Sesion;
let tecnico1: Sesion;
let tecnico2: Sesion;
let supervisor: Sesion;

beforeAll(async () => {
  [usuario1, usuario2, tecnico1, tecnico2, supervisor] = await Promise.all([
    loginComo('usuario1'),
    loginComo('usuario2'),
    loginComo('tecnico1'),
    loginComo('tecnico2'),
    loginComo('supervisor'),
  ]);
});

afterAll(() => prisma.$disconnect());

describe('Health check (GET /api/v1/health)', () => {
  it('responde 200 con base de datos activa', async () => {
    const res = await request(app).get('/api/v1/health');
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({ status: 'ok', database: 'up' });
    expect(typeof res.body.uptime).toBe('number');
    expect(typeof res.body.timestamp).toBe('string');
  });

  it('devuelve 404 uniforme en rutas inexistentes', async () => {
    const res = await request(app).get('/api/v1/ruta-que-no-existe');
    expect(res.status).toBe(404);
    expect(res.body.error.code).toBe('NOT_FOUND');
  });
});

describe('Aislamiento de incidencias entre usuarios y técnicos', () => {
  it('USUARIO solo lista incidencias creadas por sí mismo', async () => {
    const res = await request(app).get('/api/v1/incidencias').set(usuario1.auth);
    expect(res.status).toBe(200);
    expect(res.body.data.length).toBeGreaterThan(0);
    for (const inc of res.body.data) {
      expect(inc.creadoPor.id).toBe(usuario1.id);
    }
  });

  it('USUARIO recibe 404 al consultar detalle, bitácora o comentar una incidencia de otro usuario', async () => {
    const detalle = await request(app).get(`/api/v1/incidencias/${INC_U2_T2_ABIERTA}`).set(usuario1.auth);
    const logs = await request(app).get(`/api/v1/incidencias/${INC_U2_T2_ABIERTA}/logs`).set(usuario1.auth);
    const coment = await request(app)
      .post(`/api/v1/incidencias/${INC_U2_T2_ABIERTA}/comentarios`)
      .set(usuario1.auth)
      .send({ comentario: 'Intento de acceso cruzado' });

    expect(detalle.status).toBe(404);
    expect(logs.status).toBe(404);
    expect(coment.status).toBe(404);
  });

  it('TECNICO solo lista incidencias asignadas a sí mismo', async () => {
    const res = await request(app).get('/api/v1/incidencias').set(tecnico1.auth);
    expect(res.status).toBe(200);
    expect(res.body.data.length).toBeGreaterThan(0);
    for (const inc of res.body.data) {
      expect(inc.tecnicoAsignado?.id).toBe(tecnico1.id);
    }
  });

  it('TECNICO recibe 404 al operar sobre incidencias sin asignar o asignadas a otro técnico', async () => {
    const sinAsignar = await request(app)
      .patch(`/api/v1/incidencias/${INC_U1_SIN_ASIGNAR}/estado`)
      .set(tecnico1.auth)
      .send({ estado: EstadoIncidencia.EN_PROCESO });

    const deOtroTecnico = await request(app)
      .patch(`/api/v1/incidencias/${INC_U2_T2_ABIERTA}/diagnostico`)
      .set(tecnico1.auth)
      .send({ diagnostico: 'Intento sobre ticket ajeno' });

    expect(sinAsignar.status).toBe(404);
    expect(deOtroTecnico.status).toBe(404);
  });

  it('SUPERVISOR visualiza el tablero global completo y filtra sin asignar', async () => {
    const global = await request(app).get('/api/v1/incidencias').set(supervisor.auth);
    expect(global.status).toBe(200);
    const creadores = new Set(global.body.data.map((i: { creadoPor: { id: string } }) => i.creadoPor.id));
    expect(creadores.has(usuario1.id)).toBe(true);
    expect(creadores.has(usuario2.id)).toBe(true);

    const sinAsignar = await request(app).get('/api/v1/incidencias?sinAsignar=true').set(supervisor.auth);
    expect(sinAsignar.status).toBe(200);
    expect(sinAsignar.body.data.length).toBeGreaterThan(0);
    expect(sinAsignar.body.data.every((i: { tecnicoAsignado: unknown }) => i.tecnicoAsignado === null)).toBe(true);
  });
});

describe('Flujo completo, máquina de estados, borrado lógico y auditoría transaccional', () => {
  let incidenciaId: string;

  it('1. USUARIO crea una incidencia y genera log CREACION en transacción', async () => {
    const invalida = await request(app)
      .post('/api/v1/incidencias')
      .set(usuario1.auth)
      .send({ titulo: 'abc', descripcion: 'corta' });
    expect(invalida.status).toBe(400);
    expect(invalida.body.error.code).toBe('VALIDATION_ERROR');

    const res = await request(app).post('/api/v1/incidencias').set(usuario1.auth).send({
      titulo: 'Falla de red en sala de juntas norte',
      descripcion: 'Ningún puerto Ethernet de la sala de juntas norte entrega dirección IP por DHCP.',
      prioridad: Prioridad.ALTA,
    });

    expect(res.status).toBe(201);
    expect(res.body.data).toMatchObject({
      titulo: 'Falla de red en sala de juntas norte',
      prioridad: 'ALTA',
      estado: 'ABIERTA',
      diagnostico: null,
      tecnicoAsignado: null,
      creadoPor: { id: usuario1.id },
    });
    incidenciaId = res.body.data.id;
  });

  it('2. SUPERVISOR asigna y luego transfiere técnico registrando ASIGNACION y TRANSFERENCIA', async () => {
    // No se puede asignar un usuario que no sea TECNICO
    const rolInvalido = await request(app)
      .patch(`/api/v1/incidencias/${incidenciaId}/asignacion`)
      .set(supervisor.auth)
      .send({ tecnicoId: usuario2.id });
    expect(rolInvalido.status).toBe(400);

    const asignacion = await request(app)
      .patch(`/api/v1/incidencias/${incidenciaId}/asignacion`)
      .set(supervisor.auth)
      .send({ tecnicoId: tecnico1.id });
    expect(asignacion.status).toBe(200);
    expect(asignacion.body.data.tecnicoAsignado.id).toBe(tecnico1.id);

    // Reasignar al mismo técnico devuelve 409 CONFLICT
    const duplicada = await request(app)
      .patch(`/api/v1/incidencias/${incidenciaId}/asignacion`)
      .set(supervisor.auth)
      .send({ tecnicoId: tecnico1.id });
    expect(duplicada.status).toBe(409);

    // Transferencia a tecnico2
    const transferencia = await request(app)
      .patch(`/api/v1/incidencias/${incidenciaId}/asignacion`)
      .set(supervisor.auth)
      .send({ tecnicoId: tecnico2.id });
    expect(transferencia.status).toBe(200);
    expect(transferencia.body.data.tecnicoAsignado.id).toBe(tecnico2.id);
  });

  it('3. TECNICO ejecuta transiciones válidas (ABIERTA → EN_PROCESO → RESUELTA), diagnóstico y rechaza saltos (409)', async () => {
    // Saltar directo de ABIERTA a RESUELTA no está permitido
    const saltoInvalido = await request(app)
      .patch(`/api/v1/incidencias/${incidenciaId}/estado`)
      .set(tecnico2.auth)
      .send({ estado: EstadoIncidencia.RESUELTA });
    expect(saltoInvalido.status).toBe(409);

    const enProceso = await request(app)
      .patch(`/api/v1/incidencias/${incidenciaId}/estado`)
      .set(tecnico2.auth)
      .send({ estado: EstadoIncidencia.EN_PROCESO });
    expect(enProceso.status).toBe(200);
    expect(enProceso.body.data.estado).toBe('EN_PROCESO');

    const diag = await request(app)
      .patch(`/api/v1/incidencias/${incidenciaId}/diagnostico`)
      .set(tecnico2.auth)
      .send({ diagnostico: 'Switch de distribución con VLAN mal etiquetada; se corrigió configuración en puerto trunk.' });
    expect(diag.status).toBe(200);
    expect(diag.body.data.diagnostico).toContain('Switch de distribución');

    const comentario = await request(app)
      .post(`/api/v1/incidencias/${incidenciaId}/comentarios`)
      .set(usuario1.auth)
      .send({ comentario: 'Confirmado, ya tenemos conectividad estable.' });
    expect(comentario.status).toBe(201);
    expect(comentario.body.data.accion).toBe(AccionLog.COMENTARIO);

    const resuelta = await request(app)
      .patch(`/api/v1/incidencias/${incidenciaId}/estado`)
      .set(tecnico2.auth)
      .send({ estado: EstadoIncidencia.RESUELTA });
    expect(resuelta.status).toBe(200);
    expect(resuelta.body.data.estado).toBe('RESUELTA');

    // Una incidencia RESUELTA no puede volver a EN_PROCESO ni reasignarse
    const retroceso = await request(app)
      .patch(`/api/v1/incidencias/${INC_U2_T1_RESUELTA}/estado`)
      .set(tecnico1.auth)
      .send({ estado: EstadoIncidencia.EN_PROCESO });
    expect(retroceso.status).toBe(409);

    const reasignarResuelta = await request(app)
      .patch(`/api/v1/incidencias/${incidenciaId}/asignacion`)
      .set(supervisor.auth)
      .send({ tecnicoId: tecnico1.id });
    expect(reasignarResuelta.status).toBe(409);
  });

  it('4. La bitácora devuelve la trazabilidad cronológica íntegra antes del borrado', async () => {
    const logsRes = await request(app).get(`/api/v1/incidencias/${incidenciaId}/logs`).set(supervisor.auth);
    expect(logsRes.status).toBe(200);
    const acciones = logsRes.body.data.map((l: { accion: AccionLog }) => l.accion);
    expect(acciones).toEqual([
      AccionLog.CREACION,
      AccionLog.ASIGNACION,
      AccionLog.TRANSFERENCIA,
      AccionLog.CAMBIO_ESTADO,
      AccionLog.DIAGNOSTICO,
      AccionLog.COMENTARIO,
      AccionLog.CAMBIO_ESTADO,
    ]);
  });

  it('5. SUPERVISOR aplica borrado lógico (deleted_at TIMESTAMP NULL → NOT NULL) preservando histórico en BD', async () => {
    const statsAntes = await request(app).get('/api/v1/incidencias/estadisticas').set(supervisor.auth);

    const delRes = await request(app).delete(`/api/v1/incidencias/${incidenciaId}`).set(supervisor.auth);
    expect(delRes.status).toBe(200);
    expect(delRes.body.data.id).toBe(incidenciaId);
    expect(delRes.body.data.deletedAt).toBeTruthy();

    // Ya no es visible vía API para ningún perfil (404) ni en el tablero global
    const getSup = await request(app).get(`/api/v1/incidencias/${incidenciaId}`).set(supervisor.auth);
    const getUsr = await request(app).get(`/api/v1/incidencias/${incidenciaId}`).set(usuario1.auth);
    const secondDel = await request(app).delete(`/api/v1/incidencias/${incidenciaId}`).set(supervisor.auth);
    expect(getSup.status).toBe(404);
    expect(getUsr.status).toBe(404);
    expect(secondDel.status).toBe(404);

    const statsDespues = await request(app).get('/api/v1/incidencias/estadisticas').set(supervisor.auth);
    expect(statsDespues.body.data.total).toBe(statsAntes.body.data.total - 1);

    // En PostgreSQL la fila física permanece con deleted_at != null y toda su bitácora + ELIMINACION
    const enBd = await prisma.incidencia.findUnique({ where: { id: incidenciaId } });
    expect(enBd).not.toBeNull();
    expect(enBd?.deletedAt).toBeInstanceOf(Date);

    const logsEnBd = await prisma.incidenciaLog.findMany({
      where: { incidenciaId },
      orderBy: { createdAt: 'asc' },
    });
    expect(logsEnBd).toHaveLength(8);
    expect(logsEnBd.at(-1)?.accion).toBe(AccionLog.ELIMINACION);
    expect(logsEnBd.at(-1)?.usuarioId).toBe(supervisor.id);
  });
});

describe('Idempotencia del seeder', () => {
  it('ejecutar el seeder una segunda vez no duplica usuarios ni incidencias', async () => {
    const antesUsuarios = await prisma.usuario.count();
    const antesIncidencias = await prisma.incidencia.count();
    const antesLogs = await prisma.incidenciaLog.count();

    const { execSync } = await import('node:child_process');
    const path = await import('node:path');
    execSync('npx tsx prisma/seed.ts', {
      cwd: path.resolve(__dirname, '..'),
      env: process.env,
      stdio: 'pipe',
    });

    expect(await prisma.usuario.count()).toBe(antesUsuarios);
    expect(await prisma.incidencia.count()).toBe(antesIncidencias);
    expect(await prisma.incidenciaLog.count()).toBe(antesLogs);

    // Verificar que la incidencia en proceso del seeder sigue intacta
    const seedInc = await prisma.incidencia.findUnique({ where: { id: INC_U1_T1_EN_PROCESO } });
    expect(seedInc?.estado).toBe(EstadoIncidencia.EN_PROCESO);
  });
});
