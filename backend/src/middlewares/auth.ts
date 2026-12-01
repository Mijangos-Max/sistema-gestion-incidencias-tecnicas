import type { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import type { Rol } from '@prisma/client';
import { env } from '../config/env';
import { prisma } from '../lib/prisma';
import { HttpError } from '../utils/http-error';
import type { AuthUser } from '../types/express';

interface TokenPayload {
  sub: string;
  rol: Rol;
}

function extractBearer(header: string | undefined): string | null {
  if (!header) return null;
  const [scheme, token] = header.split(' ');
  return scheme === 'Bearer' && token ? token : null;
}

/**
 * Verifica el JWT y carga el usuario desde la base de datos en cada petición,
 * de modo que un usuario eliminado o con rol modificado pierde el acceso al instante.
 */
export async function authenticate(req: Request, _res: Response, next: NextFunction): Promise<void> {
  const token = extractBearer(req.headers.authorization);
  if (!token) throw HttpError.unauthorized('Token de acceso requerido');

  let payload: TokenPayload;
  try {
    payload = jwt.verify(token, env.JWT_SECRET, { algorithms: ['HS256'] }) as TokenPayload;
  } catch {
    throw HttpError.unauthorized('Token inválido o expirado');
  }

  const usuario = await prisma.usuario.findFirst({
    where: { id: payload.sub, deletedAt: null },
    select: { id: true, nombre: true, email: true, rol: true },
  });
  if (!usuario) throw HttpError.unauthorized('Usuario no válido');

  req.user = usuario satisfies AuthUser;
  next();
}

/** Middleware RBAC: restringe el endpoint a los roles indicados (403 en caso contrario). */
export function authorize(...roles: Rol[]) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    if (!req.user) throw HttpError.unauthorized();
    if (!roles.includes(req.user.rol)) throw HttpError.forbidden();
    next();
  };
}

/** Obtiene el usuario autenticado (garantizado tras `authenticate`). */
export function currentUser(req: Request): AuthUser {
  if (!req.user) throw HttpError.unauthorized();
  return req.user;
}
