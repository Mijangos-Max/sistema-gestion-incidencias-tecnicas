import request from 'supertest';
import { createApp } from '../../src/app';

export const app = createApp();

export const PASSWORD = 'LocalDev_Incidencias_2026!';

export const CUENTAS = {
  supervisor: 'supervisor@incidencias.dev',
  tecnico1: 'tecnico1@incidencias.dev',
  tecnico2: 'tecnico2@incidencias.dev',
  usuario1: 'usuario1@incidencias.dev',
  usuario2: 'usuario2@incidencias.dev',
} as const;

export type Cuenta = keyof typeof CUENTAS;

export interface Sesion {
  token: string;
  id: string;
  auth: { Authorization: string };
}

const cache = new Map<Cuenta, Sesion>();

/** Inicia sesión con un usuario del seeder (real, contra la API) y cachea el token. */
export async function loginComo(cuenta: Cuenta): Promise<Sesion> {
  const cached = cache.get(cuenta);
  if (cached) return cached;

  const res = await request(app).post('/api/v1/auth/login').send({ email: CUENTAS[cuenta], password: PASSWORD });
  if (res.status !== 200) throw new Error(`Login fallido para ${cuenta}: ${res.status} ${JSON.stringify(res.body)}`);

  const sesion: Sesion = {
    token: res.body.data.token,
    id: res.body.data.usuario.id,
    auth: { Authorization: `Bearer ${res.body.data.token}` },
  };
  cache.set(cuenta, sesion);
  return sesion;
}
