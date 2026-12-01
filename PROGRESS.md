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
- [ ] **Fase 4 — DevOps (Docker Compose & Railway)**
  - [x] `backend/Dockerfile` multi-stage, `backend/railway.json` y `docker-compose.yml` verificados en vivo (`incidencias-db` healthy + `incidencias-api` healthy en `:3000`).
  - [ ] Despliegue público HTTPS en Railway (requiere `railway login`) + actualización de URL por defecto en Flutter, `README.md` y colección Postman.
- [ ] **Fase 5 — Entrega**
  - [x] Compilación verificada de APK release (`mobile/build/app/outputs/flutter-apk/app-release.apk`, 48.0 MB; se recompilará con la URL HTTPS final de Railway en cuanto se despliegue).
  - [x] Colección Postman completa (`postman/incidencias-api.postman_collection.json`).
  - [x] `README.md` profesional y guía de defensa técnica (`docs/DEFENSA_TECNICA.md`) listos.
  - [ ] Publicación en GitHub (`gh` autenticado como `Mijangos-Max`, pendiente confirmación de visibilidad pública/privada y nombre del repo) y despliegue en Railway (pendiente `railway login`).
