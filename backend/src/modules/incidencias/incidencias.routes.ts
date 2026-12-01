import { Router } from 'express';
import { Rol } from '@prisma/client';
import { authenticate, authorize } from '../../middlewares/auth';
import * as controller from './incidencias.controller';

export const incidenciasRouter = Router();

incidenciasRouter.use(authenticate);

// Rutas estáticas antes de las parametrizadas (/:id).
incidenciasRouter.get('/estadisticas', authorize(Rol.SUPERVISOR), controller.estadisticas);

incidenciasRouter.get('/', controller.listar); // alcance filtrado por rol en el servicio
incidenciasRouter.post('/', authorize(Rol.USUARIO), controller.crear);

incidenciasRouter.get('/:id', controller.obtener);
incidenciasRouter.get('/:id/logs', controller.listarLogs);
incidenciasRouter.post('/:id/comentarios', controller.comentar);

incidenciasRouter.patch('/:id/estado', authorize(Rol.TECNICO), controller.cambiarEstado);
incidenciasRouter.patch('/:id/diagnostico', authorize(Rol.TECNICO), controller.registrarDiagnostico);

incidenciasRouter.patch('/:id/asignacion', authorize(Rol.SUPERVISOR), controller.asignar);
incidenciasRouter.delete('/:id', authorize(Rol.SUPERVISOR), controller.eliminar);
