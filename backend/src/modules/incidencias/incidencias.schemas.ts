import { z } from 'zod';
import { EstadoIncidencia, Prioridad } from '@prisma/client';

export const idParamSchema = z.object({
  id: z.uuid('El identificador debe ser un UUID válido'),
});

export const crearIncidenciaSchema = z.object({
  titulo: z.string().trim().min(5, 'El título debe tener al menos 5 caracteres').max(120),
  descripcion: z.string().trim().min(10, 'La descripción debe tener al menos 10 caracteres').max(2000),
  prioridad: z.enum(Prioridad).default(Prioridad.MEDIA),
});

export const listarIncidenciasQuerySchema = z.object({
  estado: z.enum(EstadoIncidencia).optional(),
  prioridad: z.enum(Prioridad).optional(),
  tecnicoId: z.uuid().optional(),
  sinAsignar: z
    .enum(['true', 'false'])
    .transform((v) => v === 'true')
    .optional(),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

export const comentarioSchema = z.object({
  comentario: z.string().trim().min(1, 'El comentario no puede estar vacío').max(1000),
});

export const cambioEstadoSchema = z.object({
  estado: z.enum([EstadoIncidencia.EN_PROCESO, EstadoIncidencia.RESUELTA], {
    error: 'El estado debe ser EN_PROCESO o RESUELTA',
  }),
});

export const diagnosticoSchema = z.object({
  diagnostico: z.string().trim().min(5, 'El diagnóstico debe tener al menos 5 caracteres').max(2000),
});

export const asignacionSchema = z.object({
  tecnicoId: z.uuid('tecnicoId debe ser un UUID válido'),
});

export type CrearIncidenciaInput = z.infer<typeof crearIncidenciaSchema>;
export type ListarIncidenciasQuery = z.infer<typeof listarIncidenciasQuerySchema>;
