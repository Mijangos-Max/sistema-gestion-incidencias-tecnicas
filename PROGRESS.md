# Registro de Progreso (`PROGRESS.md`)

Última actualización: `2026-12-01`

## Estado por Fases

- [x] **Fase 0 — Preparación**
  - [x] Lectura íntegra de `prueba-tecnica-fullstack-movil.pdf` y análisis de rúbrica.
  - [x] Verificación de herramientas locales: Node.js `v24.16.0`, npm `11.13.0`, Flutter `3.24.5` / Dart `3.5.4`, OpenJDK `17.0.19`, Android SDK, Git `2.55.0`, Docker `29.5.2` / Docker Compose `v5.1.3`, Railway CLI `5.64.1`, GitHub CLI (`Mijangos-Max`).
  - [x] Inicialización del repositorio Git (`main`) y `.gitignore`.
  - [x] Contrato REST (`docs/API.md`), arquitectura y modelo relacional (`docs/ARQUITECTURA.md`), matriz de cumplimiento (`docs/MATRIZ_CUMPLIMIENTO.md`) y guía `CLAUDE.md`.
- [x] **Fase 1 — Backend (`backend/`)**
  - [x] Esquema Prisma (`usuarios`, `incidencias`, `incidencia_logs`, `deleted_at`, FKs `RESTRICT`, índices).
  - [x] Módulos `auth`, `incidencias`, `usuarios`, `health`, middlewares JWT/RBAC, validación Zod y manejo centralizado de errores.
  - [x] Seeder idempotente (`prisma/seed.ts`) con 5 cuentas de prueba y 5 incidencias con bitácora.
  - [x] Verificación de compilación estricta (`tsc --noEmit` y `npm run build` sin errores).
  - [x] Migración SQL inicial `20261201180436_init` generada, aplicada y verificada con doble ejecución idempotente de `db:seed`.
- [x] **Fase 2 — Aplicación Móvil Flutter (`mobile/`)**
  - [x] Proyecto creado (`dev.incidencias.incidencias_app`) y dependencias compatibles resueltas (`flutter_riverpod 2.6.1`, `go_router 15.1.2`, `dio 5.11.1`, `flutter_secure_storage 9.2.4`, `intl 0.19.0`, `mocktail 1.0.5`).
  - [x] Arquitectura *feature-first* por capas (`core`, `auth`, `incidencias` con `domain`, `data`, `application`, `presentation`), Material 3 claro/oscuro, responsiva y accesible en español para los 3 roles (`USUARIO`, `TECNICO`, `SUPERVISOR`).
- [x] **Fase 3 — Testing Automatizado (QA)**
  - [x] Backend (Vitest + Supertest contra PostgreSQL real `incidencias_test`): **3 archivos / 33 tests aprobados** (`auth.test.ts`, `rbac.test.ts`, `incidencias.test.ts`).
  - [x] Frontend (`flutter analyze` con 0 issues + **14 tests unitarios y de widgets aprobados** + **1 test E2E real** contra la API Dockerizada recorriendo `USUARIO → SUPERVISOR → TECNICO → SUPERVISOR`).
- [x] **Fase 4 — DevOps (Docker Compose & Railway)**
  - [x] `backend/Dockerfile` multi-stage, `backend/railway.json` y `docker-compose.yml` verificados en vivo (`incidencias-db` healthy + `incidencias-api` healthy en `:3000`).
  - [x] Despliegue público HTTPS operativo en Railway (`https://api-production-4da70be6.up.railway.app`) con PostgreSQL gestionado, migraciones y seeders automáticos verificados en `/api/v1/health` y `/api/v1/incidencias/estadisticas`.
  - [x] Aplicación Flutter (`mobile/lib/core/config/app_config.dart`), colección Postman y `README.md` conectados por defecto a `https://api-production-4da70be6.up.railway.app/api/v1`.
- [x] **Fase 5 — Entrega y Cierre de Seguridad**
  - [x] APK release `v1.0.0` (`48.0 MB`, `SHA-256: 651ddfc6...`) verificado sin recompilación innecesaria tras pruebas manuales exitosas en dispositivo Android físico con datos móviles (`docs/PRUEBAS_MANUALES.md`).
  - [x] Restablecimiento transaccional de las 5 incidencias originales de demostración en Railway con un despliegue único `RESTORE_DEMO_DATA=true` (`total: 5`, `ABIERTA: 3`, `EN_PROCESO: 1`, `RESUELTA: 1`, `sinAsignar: 2`), previo respaldo de la bitácora existente.
  - [x] Rotación de contraseñas por rol en producción (`SEED_PASSWORD_SUPERVISOR`, `SEED_PASSWORD_TECNICO`, `SEED_PASSWORD_USUARIO`) e invalidación de sesiones previas mediante renovación de `JWT_SECRET`. Verificado: contraseña anterior `401` y nuevas `200` en las 5 cuentas. Variables temporales (`SYNC_DEMO_PASSWORDS`, `RESTORE_DEMO_DATA`) y la `SEED_PASSWORD` común eliminadas de Railway.
  - [x] Contraseña anterior retirada de documentación, colección Postman, pruebas y notas del Release `v1.0.0`. Permanece en el historial de Git, pero ya está revocada en producción.
  - [x] Repositorio confirmado en visibilidad `PRIVATE`. `JWT_SECRET` y credenciales de PostgreSQL de producción nunca se versionaron.
  - [ ] Otorgar acceso al repositorio al equipo evaluador de NextGen Systems y enviar la entrega (credenciales por canal privado).
