import type { z } from 'zod';
import { HttpError } from './http-error';

/** Valida `data` con un esquema Zod; lanza 400 con el detalle de cada campo inválido. */
export function parse<T extends z.ZodType>(schema: T, data: unknown): z.infer<T> {
  const result = schema.safeParse(data);
  if (!result.success) {
    throw HttpError.badRequest(
      'Datos de entrada inválidos',
      result.error.issues.map((issue) => ({
        path: issue.path.join('.') || '(root)',
        message: issue.message,
      })),
    );
  }
  return result.data;
}
