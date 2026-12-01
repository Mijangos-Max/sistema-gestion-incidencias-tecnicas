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
- [ ] **Fase 2 — Aplicación Móvil Flutter (`mobile/`)** *(en progreso en paralelo)*
  - [x] Proyecto creado (`dev.incidencias.incidencias_app`) y dependencias compatibles resueltas (`flutter_riverpod`, `go_router`, `dio`, `flutter_secure_storage`, `intl`, `mocktail`).
  - [ ] Implementación de capas `core`, `auth` e `incidencias` para los 3 roles (`USUARIO`, `TECNICO`, `SUPERVISOR`).
- [ ] **Fase 3 — Testing Automatizado (QA)** *(backend completado; Flutter en progreso)*
  - [x] Suites backend ejecutadas en PostgreSQL real (`incidencias_test`): **3 archivos / 33 tests aprobados** (`auth.test.ts`, `rbac.test.ts`, `incidencias.test.ts`).
  - [ ] Suites Flutter unitarias (Riverpod) + widgets (guards `go_router` y validaciones) + `flutter analyze`.
- [ ] **Fase 4 — DevOps (Docker Compose & Railway)**
  - [x] `backend/Dockerfile` multi-stage, `backend/railway.json` y `docker-compose.yml` verificados en vivo (`incidencias-db` healthy + `incidencias-api` healthy en `:3000`).
  - [ ] Despliegue público HTTPS en Railway (requiere autorización `railway login`) + conexión de Flutter a la URL pública.
- [ ] **Fase 5 — Entrega**
  - [ ] Generación de APK release.
  - [x] Colección Postman completa (`postman/incidencias-api.postman_collection.json`).
  - [x] `README.md` profesional y guía de defensa técnica (`docs/DEFENSA_TECNICA.md`) listos (pendiente insertar URL final de Railway).
