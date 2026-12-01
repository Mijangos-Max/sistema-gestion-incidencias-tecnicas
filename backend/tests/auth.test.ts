import { afterAll, describe, expect, it } from 'vitest';
import request from 'supertest';
import jwt from 'jsonwebtoken';
import { prisma } from '../src/lib/prisma';
import { app, CUENTAS, PASSWORD } from './helpers/api';

afterAll(() => prisma.$disconnect());

describe('Autenticación (POST /api/v1/auth/login)', () => {
  it('emite un JWT firmado con el id y el rol del usuario', async () => {
    const res = await request(app).post('/api/v1/auth/login').send({ email: CUENTAS.usuario1, password: PASSWORD });

    expect(res.status).toBe(200);
    const { token, usuario } = res.body.data;
    expect(token).toMatch(/^[\w-]+\.[\w-]+\.[\w-]+$/);

    const payload = jwt.verify(token, process.env.JWT_SECRET as string) as jwt.JwtPayload;
    expect(payload.sub).toBe(usuario.id);
    expect(payload.rol).toBe('USUARIO');
    expect(payload.exp).toBeGreaterThan(Math.floor(Date.now() / 1000));

    expect(usuario).toMatchObject({ email: CUENTAS.usuario1, rol: 'USUARIO' });
    expect(usuario).not.toHaveProperty('passwordHash');
  });

  it('normaliza el email (mayúsculas y espacios)', async () => {
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: `  ${CUENTAS.supervisor.toUpperCase()} `, password: PASSWORD });
    expect(res.status).toBe(200);
    expect(res.body.data.usuario.rol).toBe('SUPERVISOR');
  });

  it('rechaza una contraseña incorrecta con 401', async () => {
    const res = await request(app).post('/api/v1/auth/login').send({ email: CUENTAS.usuario1, password: 'incorrecta' });
    expect(res.status).toBe(401);
    expect(res.body.error).toEqual({ code: 'UNAUTHORIZED', message: 'Credenciales inválidas' });
    expect(res.body).not.toHaveProperty('data');
  });

  it('rechaza un email inexistente con 401 y el mismo mensaje (sin enumeración de usuarios)', async () => {
    const res = await request(app).post('/api/v1/auth/login').send({ email: 'nadie@incidencias.dev', password: PASSWORD });
    expect(res.status).toBe(401);
    expect(res.body.error.message).toBe('Credenciales inválidas');
  });

  it('valida el cuerpo de la petición con 400', async () => {
    const res = await request(app).post('/api/v1/auth/login').send({ email: 'no-es-email' });
    expect(res.status).toBe(400);
    expect(res.body.error.code).toBe('VALIDATION_ERROR');
    const paths = res.body.error.details.map((d: { path: string }) => d.path);
    expect(paths).toEqual(expect.arrayContaining(['email', 'password']));
  });

  it('las contraseñas se almacenan como hash bcrypt, nunca en texto plano', async () => {
    const usuario = await prisma.usuario.findUniqueOrThrow({ where: { email: CUENTAS.usuario1 } });
    expect(usuario.passwordHash).not.toBe(PASSWORD);
    expect(usuario.passwordHash).toMatch(/^\$2[aby]\$\d{2}\$/);
  });
});

describe('Protección de rutas con JWT (GET /api/v1/auth/me)', () => {
  it('devuelve 401 sin token', async () => {
    const res = await request(app).get('/api/v1/auth/me');
    expect(res.status).toBe(401);
    expect(res.body.error.code).toBe('UNAUTHORIZED');
  });

  it('devuelve 401 con un token manipulado', async () => {
    const res = await request(app).get('/api/v1/auth/me').set('Authorization', 'Bearer abc.def.ghi');
    expect(res.status).toBe(401);
  });

  it('devuelve 401 con un token firmado con otro secreto', async () => {
    const usuario = await prisma.usuario.findUniqueOrThrow({ where: { email: CUENTAS.supervisor } });
    const falso = jwt.sign({ rol: 'SUPERVISOR' }, 'otro-secreto-cualquiera-de-32-caracteres!!', { subject: usuario.id });
    const res = await request(app).get('/api/v1/auth/me').set('Authorization', `Bearer ${falso}`);
    expect(res.status).toBe(401);
  });

  it('devuelve 401 con un token expirado', async () => {
    const usuario = await prisma.usuario.findUniqueOrThrow({ where: { email: CUENTAS.usuario1 } });
    const expirado = jwt.sign({ rol: 'USUARIO' }, process.env.JWT_SECRET as string, {
      subject: usuario.id,
      expiresIn: -10,
    });
    const res = await request(app).get('/api/v1/auth/me').set('Authorization', `Bearer ${expirado}`);
    expect(res.status).toBe(401);
    expect(res.body.error.message).toBe('Token inválido o expirado');
  });

  it('devuelve el perfil con un token válido', async () => {
    const login = await request(app).post('/api/v1/auth/login').send({ email: CUENTAS.tecnico1, password: PASSWORD });
    const res = await request(app).get('/api/v1/auth/me').set('Authorization', `Bearer ${login.body.data.token}`);
    expect(res.status).toBe(200);
    expect(res.body.data).toMatchObject({ email: CUENTAS.tecnico1, rol: 'TECNICO' });
  });
});
