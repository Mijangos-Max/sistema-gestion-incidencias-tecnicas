import type { Rol } from '@prisma/client';

export interface AuthUser {
  id: string;
  nombre: string;
  email: string;
  rol: Rol;
}

declare global {
  // eslint-disable-next-line @typescript-eslint/no-namespace
  namespace Express {
    interface Request {
      user?: AuthUser;
    }
  }
}

export {};
