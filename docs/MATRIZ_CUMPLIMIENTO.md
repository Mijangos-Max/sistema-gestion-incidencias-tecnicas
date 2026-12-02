# Matriz de Cumplimiento y Criterios de Aceptación

Fuente oficial: `prueba-tecnica-fullstack-movil.pdf` — *Evaluación Técnica | Desarrollador Full Stack Móvil (Flutter + TS) — Sistema de Gestión de Incidencias*.

---

## 1. Análisis de la Rúbrica Oficial de Evaluación

| Criterio Oficial | Peso | Aspectos Evaluados en el PDF | Estrategia de Cumplimiento en este Proyecto |
|---|---:|---|---|
| **Arquitectura Móvil (Flutter)** | **30%** | Gestión de estado limpia (`Bloc`/`Riverpod`), `go_router` declarativo, UX amigable y desacoplamiento de capas. | Arquitectura *feature-first* por capas (`domain`, `data`, `application`, `presentation`), `flutter_riverpod` (`Notifier`/`AsyncNotifier`), `go_router` con `refreshListenable` reactivo sin recrear el router, Material 3 responsivo y accesible en español. |
| **Backend & TypeScript** | **25%** | Tipado estricto, controladores, servicios, middlewares RBAC, ORM con migraciones y manejo de errores. | Node.js 20+ con `strict: true` + `noUncheckedIndexedAccess`, separación `routes → controller → service → prisma`, validación Zod, middlewares `authenticate` + `authorize(...roles)`, migraciones SQL versionadas y `errorHandler` centralizado. |
| **DevOps & Deploy (Railway)** | **20%** | API y base de datos operativa en vivo en Railway, `docker-compose.yml` local funcional y variables de entorno. | `Dockerfile` multi-stage no-root con `prisma migrate deploy` + seed idempotente al iniciar, `docker-compose.yml` con PostgreSQL 16 + healthcheck + API en un solo comando, despliegue en Railway con PostgreSQL gestionado y HTTPS público. |
| **Aseguramiento de Calidad** | **15%** | Pruebas automatizadas ejecutables en backend y frontend con aserciones significativas. | Backend: Vitest + Supertest contra PostgreSQL real (`incidencias_test`) probando JWT, 401, RBAC 403, aislamiento entre usuarios/técnicos, transiciones de estado, borrado lógico y bitácora. Frontend: `flutter test` unitario (Riverpod) + widgets (guards `go_router` y formularios) + `flutter analyze` limpio. |
| **Documentación y Seeders** | **10%** | README claro y completo, seeders con datos consistentes y colección de endpoints lista para pruebas. | `README.md` paso a paso (con y sin Docker), credenciales de prueba, URL Railway, `postman/` con colección Postman v2.1 completa, `docs/ARQUITECTURA.md`, `docs/API.md` y guía de defensa técnica. |

---

## 2. Requisitos Obligatorios Extraídos del PDF y Matriz de Trazabilidad

### 2.1 Stack Tecnológico Exigido

| ID | Requisito Oficial (PDF §2) | Implementación | Ubicación / Evidencia | Estado |
|---|---|---|---|---|
| ST-01 | Flutter 3.x con Dart 3, Material 3, UI responsiva y manejo de estados | Flutter 3.24.5, Dart 3.5.4, `useMaterial3: true`, `ResponsiveBody` | `mobile/pubspec.yaml`, `mobile/lib/core/theme/` | Cumplido |
| ST-02 | `flutter_bloc` o `flutter_riverpod` con separación de lógica y vistas | `flutter_riverpod ^2.6.1` (`Notifier`/`AsyncNotifier`), repositorios inyectados | `mobile/lib/features/*/application/` | Cumplido |
| ST-03 | `go_router` declarativo con redirección reactiva según autenticación (Guards) | `go_router ^15.1.2` con `refreshListenable` conectado al estado de sesión y rol | `mobile/lib/core/router/app_router.dart` | Cumplido |
| ST-04 | Node.js 20+ con TypeScript en modo estricto y Express / Fastify / NestJS | Node.js >=20.19, TypeScript 5.9 (`strict: true`), Express 5 | `backend/package.json`, `backend/tsconfig.json` | Cumplido |
| ST-05 | PostgreSQL relacional con integridad referencial, claves foráneas y migraciones | PostgreSQL 16, FKs `ON DELETE RESTRICT ON UPDATE CASCADE`, migración `20261201180436_init` | `backend/prisma/schema.prisma`, `backend/prisma/migrations/` | Cumplido |
| ST-06 | ORM (`Prisma`, `Sequelize` o `TypeORM`) con seeders iniciales y roles precargados | Prisma ORM 6.19 + `prisma/seed.ts` idempotente con 3 roles y 5 incidencias trazadas | `backend/prisma/seed.ts` | Cumplido |
| ST-07 | Docker y Docker Compose (`docker-compose up --build` levanta DB y API local) | `docker-compose.yml` + `backend/Dockerfile` multi-stage verificados (`healthy`) | `docker-compose.yml`, `backend/Dockerfile` | Cumplido |
| ST-08 | Railway con API en vivo y PostgreSQL gestionado bajo HTTPS | `https://api-production-4da70be6.up.railway.app` + PostgreSQL gestionado + migraciones/seeders automáticos | `backend/railway.json`, `/api/v1/health` (`200 OK`) | Cumplido |

### 2.2 Requerimientos Funcionales, RBAC y Modelo de Datos (PDF §3)

| ID | Requisito Oficial | Criterio de Aceptación | Endpoint / Módulo | Estado |
|---|---|---|---|---|
| RF-01 | Autenticación JWT y RBAC en backend | Login emite JWT HS256; contraseñas con `bcrypt`; rutas validan token (401) y rol (403) | `POST /api/v1/auth/login`, `GET /api/v1/auth/me`, `middlewares/auth.ts` | Cumplido |
| RF-02 | Rol `USUARIO`: crear tickets de soporte | `POST /api/v1/incidencias` crea incidencia `ABIERTA` + log `CREACION` en transacción | `incidencias.service.ts#crear` | Cumplido |
| RF-03 | Rol `USUARIO`: consultar estado de sus propios reportes | `GET /api/v1/incidencias` y `GET /:id` filtran `creado_por_id = user.id`; ajenas devuelven 404 | `incidencias.service.ts#visibilidadPorRol` | Cumplido |
| RF-04 | Rol `USUARIO`: agregar notas o comentarios | `POST /api/v1/incidencias/:id/comentarios` registra `COMENTARIO` en `incidencia_logs` | `incidencias.service.ts#comentar` | Cumplido |
| RF-05 | Rol `TECNICO`: visualizar tickets asignados | `GET /api/v1/incidencias` filtra `tecnico_asignado_id = user.id` | `incidencias.service.ts#visibilidadPorRol` | Cumplido |
| RF-06 | Rol `TECNICO`: actualizar estatus operativo (`EN_PROCESO`, `RESUELTA`) | `PATCH /api/v1/incidencias/:id/estado` valida máquina `ABIERTA → EN_PROCESO → RESUELTA` (409 si inválida) + log `CAMBIO_ESTADO` | `incidencias.service.ts#cambiarEstado` | Cumplido |
| RF-07 | Rol `TECNICO`: documentar diagnósticos | `PATCH /api/v1/incidencias/:id/diagnostico` guarda diagnóstico + log `DIAGNOSTICO` en transacción | `incidencias.service.ts#registrarDiagnostico` | Cumplido |
| RF-08 | Rol `SUPERVISOR`: visualizar tablero global de tickets | `GET /api/v1/incidencias` (global + filtros) y `GET /api/v1/incidencias/estadisticas` | `incidencias.service.ts#listar`, `#estadisticas` | Cumplido |
| RF-09 | Rol `SUPERVISOR`: asignar y transferir técnicos responsables | `PATCH /api/v1/incidencias/:id/asignacion` + `GET /api/v1/usuarios/tecnicos`; registra `ASIGNACION` o `TRANSFERENCIA` | `incidencias.service.ts#asignar` | Cumplido |
| RF-10 | Rol `SUPERVISOR`: realizar borrado lógico (*soft-delete*) | `DELETE /api/v1/incidencias/:id` marca `deleted_at = NOW()` + log `ELIMINACION`; oculta en consultas y preserva histórico | `incidencias.service.ts#eliminar` | Cumplido |
| MD-01 | Tablas `usuarios`, `incidencias` e `incidencia_logs` con `deleted_at TIMESTAMP NULL` | Mapeo físico exacto `@@map("usuarios")`, `@@map("incidencias")`, `@@map("incidencia_logs")`, `@map("deleted_at")` | `backend/prisma/schema.prisma` | Cumplido |

### 2.3 Pruebas Automatizadas Mínimas (PDF §5) y Entregables (PDF §6)

| ID | Requisito Oficial | Evidencia Verificable | Estado |
|---|---|---|---|
| QA-01 | Backend: emisión de JWT y rechazo de credenciales inválidas (`401`) | `backend/tests/auth.test.ts` (11/11 aprobados en PostgreSQL real) | Cumplido |
| QA-02 | Backend: usuario regular recibe `403 Forbidden` en endpoints de supervisor | `backend/tests/rbac.test.ts` (9/9 aprobados en PostgreSQL real) | Cumplido |
| QA-03 | Backend adicional: aislamiento de datos, máquina de estados, soft-delete y bitácora | `backend/tests/incidencias.test.ts` (13/13 aprobados en PostgreSQL real) | Cumplido |
| QA-04 | Frontend: test unitario Riverpod (`Cargando → Éxito / Error`) | `mobile/test/features/auth/auth_controller_test.dart`, `incidencias_list_notifier_test.dart` | Cumplido |
| QA-05 | Frontend: test de Widget para guard reactivo de rutas y validación de formularios | `mobile/test/core/router/app_router_guard_test.dart` + `live_api_e2e_test.dart` (E2E real) | Cumplido |
| EN-01 | Repositorio Git estructurado sin secretos expuestos | https://github.com/Mijangos-Max/sistema-gestion-incidencias-tecnicas (`PRIVATE`) | Cumplido |
| EN-02 | URL pública HTTPS en Railway con `/api/v1/health` operativo | https://api-production-4da70be6.up.railway.app/api/v1/health (`{"status":"ok","database":"up"}`) | Cumplido |
| EN-03 | Código fuente Flutter compilable + APK generado y probado en físico | `mobile/` + Release `v1.0.0` (`app-release.apk`, 48.0 MB) + `docs/PRUEBAS_MANUALES.md` | Cumplido |
| EN-04 | Colección Postman JSON exportada con todos los endpoints mapeados | `postman/incidencias-api.postman_collection.json` (variables parametrizadas sin secretos) | Cumplido |
| EN-05 | `README.md` profesional (con/sin Docker, cuentas seeders, URL Railway) y guía de entrevista | `README.md`, `docs/DEFENSA_TECNICA.md`, `docs/PRUEBAS_MANUALES.md` | Cumplido |
