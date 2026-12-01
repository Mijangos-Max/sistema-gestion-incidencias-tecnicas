import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import request from 'supertest';
import { prisma } from '../src/lib/prisma';
import { app, loginComo, type Sesion } from './helpers/api';

// Incidencias del seeder
const INC_USUARIO1_ASIGNADA_T1 = '00000000-0000-4000-8000-000000000001';
const INC_USUARIO2_ASIGNADA_T2 = '00000000-0000-4000-8000-000000000003';

let usuario: Sesion;
let tecnico: Sesion;
let tecnico2: Sesion;
let supervisor: Sesion;

beforeAll(async () => {
  [usuario, tecnico, tecnico2, supervisor] = await Promise.all([
    loginComo('usuario1'),
    loginComo('tecnico1'),
    loginComo('tecnico2'),
    loginComo('supervisor'),
  ]);
});

afterAll(() => prisma.$disconnect());

describe('RBAC: endpoints de SUPERVISOR', () => {
  it('USUARIO recibe 403 al consultar el tablero global (estadísticas)', async () => {
    const res = await request(app).get('/api/v1/incidencias/estadisticas').set(usuario.auth);
    expect(res.status).toBe(403);
    expect(res.body.error.code).toBe('FORBIDDEN');
  });

  it('USUARIO recibe 403 al listar técnicos', async () => {
    const res = await request(app).get('/api/v1/usuarios/tecnicos').set(usuario.auth);
    expect(res.status).toBe(403);
  });

  it('USUARIO recibe 403 al asignar un técnico y la incidencia no cambia', async () => {
    const res = await request(app)
      .patch(`/api/v1/incidencias/${INC_USUARIO1_ASIGNADA_T1}/asignacion`)
      .set(usuario.auth)
      .send({ tecnicoId: tecnico2.id });
    expect(res.status).toBe(403);

    const inc = await prisma.incidencia.findUniqueOrThrow({ where: { id: INC_USUARIO1_ASIGNADA_T1 } });
    expect(inc.tecnicoAsignadoId).toBe(tecnico.id);
  });

  it('USUARIO recibe 403 al intentar el borrado lógico y el registro sigue activo', async () => {
    const res = await request(app).delete(`/api/v1/incidencias/${INC_USUARIO1_ASIGNADA_T1}`).set(usuario.auth);
    expect(res.status).toBe(403);

    const inc = await prisma.incidencia.findUniqueOrThrow({ where: { id: INC_USUARIO1_ASIGNADA_T1 } });
    expect(inc.deletedAt).toBeNull();
  });

  it('TECNICO también recibe 403 en endpoints de supervisor', async () => {
    const del = await request(app).delete(`/api/v1/incidencias/${INC_USUARIO1_ASIGNADA_T1}`).set(tecnico.auth);
    const stats = await request(app).get('/api/v1/incidencias/estadisticas').set(tecnico.auth);
    expect(del.status).toBe(403);
    expect(stats.status).toBe(403);
  });

  it('SUPERVISOR sí accede (200)', async () => {
    const stats = await request(app).get('/api/v1/incidencias/estadisticas').set(supervisor.auth);
    const tecnicos = await request(app).get('/api/v1/usuarios/tecnicos').set(supervisor.auth);
    expect(stats.status).toBe(200);
    expect(tecnicos.status).toBe(200);
    expect(tecnicos.body.data.every((t: { id: string }) => [tecnico.id, tecnico2.id].includes(t.id))).toBe(true);
  });

  it('sin token se responde 401 (no 403)', async () => {
    const res = await request(app).get('/api/v1/incidencias/estadisticas');
    expect(res.status).toBe(401);
  });
});

describe('RBAC: acciones por rol', () => {
  it('solo USUARIO puede crear incidencias (TECNICO y SUPERVISOR → 403)', async () => {
    const body = { titulo: 'Prueba de permisos', descripcion: 'Descripción suficientemente larga' };
    const t = await request(app).post('/api/v1/incidencias').set(tecnico.auth).send(body);
    const s = await request(app).post('/api/v1/incidencias').set(supervisor.auth).send(body);
    expect(t.status).toBe(403);
    expect(s.status).toBe(403);
  });

  it('USUARIO y SUPERVISOR no pueden cambiar el estado operativo (403)', async () => {
    const u = await request(app)
      .patch(`/api/v1/incidencias/${INC_USUARIO1_ASIGNADA_T1}/estado`)
      .set(usuario.auth)
      .send({ estado: 'RESUELTA' });
    const s = await request(app)
      .patch(`/api/v1/incidencias/${INC_USUARIO2_ASIGNADA_T2}/diagnostico`)
      .set(supervisor.auth)
      .send({ diagnostico: 'Intento no autorizado' });
    expect(u.status).toBe(403);
    expect(s.status).toBe(403);
  });
});
