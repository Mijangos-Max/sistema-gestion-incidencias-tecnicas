import type { Request, Response } from 'express';
import { currentUser } from '../../middlewares/auth';
import { parse } from '../../utils/validate';
import {
  asignacionSchema,
  cambioEstadoSchema,
  comentarioSchema,
  crearIncidenciaSchema,
  diagnosticoSchema,
  idParamSchema,
  listarIncidenciasQuerySchema,
} from './incidencias.schemas';
import * as service from './incidencias.service';

export async function crear(req: Request, res: Response): Promise<void> {
  const input = parse(crearIncidenciaSchema, req.body);
  res.status(201).json({ data: await service.crear(input, currentUser(req)) });
}

export async function listar(req: Request, res: Response): Promise<void> {
  const query = parse(listarIncidenciasQuerySchema, req.query);
  res.status(200).json(await service.listar(query, currentUser(req)));
}

export async function estadisticas(_req: Request, res: Response): Promise<void> {
  res.status(200).json({ data: await service.estadisticas() });
}

export async function obtener(req: Request, res: Response): Promise<void> {
  const { id } = parse(idParamSchema, req.params);
  res.status(200).json({ data: await service.obtener(id, currentUser(req)) });
}

export async function listarLogs(req: Request, res: Response): Promise<void> {
  const { id } = parse(idParamSchema, req.params);
  res.status(200).json({ data: await service.listarLogs(id, currentUser(req)) });
}

export async function comentar(req: Request, res: Response): Promise<void> {
  const { id } = parse(idParamSchema, req.params);
  const { comentario } = parse(comentarioSchema, req.body);
  res.status(201).json({ data: await service.comentar(id, comentario, currentUser(req)) });
}

export async function cambiarEstado(req: Request, res: Response): Promise<void> {
  const { id } = parse(idParamSchema, req.params);
  const { estado } = parse(cambioEstadoSchema, req.body);
  res.status(200).json({ data: await service.cambiarEstado(id, estado, currentUser(req)) });
}

export async function registrarDiagnostico(req: Request, res: Response): Promise<void> {
  const { id } = parse(idParamSchema, req.params);
  const { diagnostico } = parse(diagnosticoSchema, req.body);
  res.status(200).json({ data: await service.registrarDiagnostico(id, diagnostico, currentUser(req)) });
}

export async function asignar(req: Request, res: Response): Promise<void> {
  const { id } = parse(idParamSchema, req.params);
  const { tecnicoId } = parse(asignacionSchema, req.body);
  res.status(200).json({ data: await service.asignar(id, tecnicoId, currentUser(req)) });
}

export async function eliminar(req: Request, res: Response): Promise<void> {
  const { id } = parse(idParamSchema, req.params);
  res.status(200).json({ data: await service.eliminar(id, currentUser(req)) });
}
