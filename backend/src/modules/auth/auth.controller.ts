import type { Request, Response } from 'express';
import { currentUser } from '../../middlewares/auth';
import { parse } from '../../utils/validate';
import { loginSchema } from './auth.schemas';
import * as authService from './auth.service';

export async function login(req: Request, res: Response): Promise<void> {
  const input = parse(loginSchema, req.body);
  const result = await authService.login(input);
  res.status(200).json({ data: result });
}

export async function me(req: Request, res: Response): Promise<void> {
  const usuario = await authService.getProfile(currentUser(req).id);
  res.status(200).json({ data: usuario });
}
