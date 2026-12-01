import bcrypt from 'bcryptjs';
import jwt, { type SignOptions } from 'jsonwebtoken';
import type { Usuario } from '@prisma/client';
import { env } from '../../config/env';
import { prisma } from '../../lib/prisma';
import { HttpError } from '../../utils/http-error';
import type { LoginInput } from './auth.schemas';

export interface UsuarioDto {
  id: string;
  nombre: string;
  email: string;
  rol: Usuario['rol'];
  createdAt: Date;
}

export function toUsuarioDto(u: Pick<Usuario, 'id' | 'nombre' | 'email' | 'rol' | 'createdAt'>): UsuarioDto {
  return { id: u.id, nombre: u.nombre, email: u.email, rol: u.rol, createdAt: u.createdAt };
}

// Hash válido usado para igualar el tiempo de respuesta cuando el email no existe
// (mitiga la enumeración de usuarios por tiempo de respuesta).
const DUMMY_HASH = bcrypt.hashSync('dummy-password-for-timing', 10);

export function signToken(usuario: Pick<Usuario, 'id' | 'rol'>): string {
  return jwt.sign({ rol: usuario.rol }, env.JWT_SECRET, {
    subject: usuario.id,
    algorithm: 'HS256',
    expiresIn: env.JWT_EXPIRES_IN as SignOptions['expiresIn'],
  });
}

export async function login(input: LoginInput): Promise<{ token: string; usuario: UsuarioDto }> {
  const usuario = await prisma.usuario.findFirst({ where: { email: input.email, deletedAt: null } });

  const passwordOk = await bcrypt.compare(input.password, usuario?.passwordHash ?? DUMMY_HASH);
  if (!usuario || !passwordOk) {
    throw HttpError.unauthorized('Credenciales inválidas');
  }

  return { token: signToken(usuario), usuario: toUsuarioDto(usuario) };
}

export async function getProfile(id: string): Promise<UsuarioDto> {
  const usuario = await prisma.usuario.findFirst({ where: { id, deletedAt: null } });
  if (!usuario) throw HttpError.unauthorized('Usuario no válido');
  return toUsuarioDto(usuario);
}
