import { Router } from 'express';
import rateLimit from 'express-rate-limit';
import { env } from '../../config/env';
import { authenticate } from '../../middlewares/auth';
import * as controller from './auth.controller';

// Limita intentos de login por IP para mitigar fuerza bruta (desactivado en tests).
const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 20,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  skip: () => env.NODE_ENV === 'test',
  handler: (_req, res) => {
    res.status(429).json({
      error: { code: 'TOO_MANY_REQUESTS', message: 'Demasiados intentos. Intenta de nuevo más tarde.' },
    });
  },
});

export const authRouter = Router();

authRouter.post('/login', loginLimiter, controller.login);
authRouter.get('/me', authenticate, controller.me);
