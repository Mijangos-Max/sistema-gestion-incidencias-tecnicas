# CLAUDE.md — Guía Técnica para Agentes y Desarrolladores

Contexto operativo del repositorio **Sistema de Gestión de Incidencias Técnicas** (evaluación Full Stack Móvil: Flutter 3 + Node.js/TypeScript + PostgreSQL + Docker + Railway).

## Fuente de Verdad y Documentación

1. `prueba-tecnica-fullstack-movil.pdf` — enunciado oficial y rúbrica (30% Flutter, 25% Backend TS, 20% DevOps/Railway, 15% QA, 10% Docs/Seeders).
2. `docs/API.md` — contrato REST `/api/v1` compartido entre `backend/` y `mobile/`. No modificar nombres de campos ni códigos HTTP sin sincronizar ambos lados.
3. `docs/ARQUITECTURA.md` y `docs/MATRIZ_CUMPLIMIENTO.md` — diseño técnico y trazabilidad de requisitos.
4. `PROGRESS.md` — estado real verificado por fases. Actualizar al cerrar cada hito.

## Estructura del Repositorio

- `backend/` — API REST Express 5 + TypeScript estricto + Prisma 6 + PostgreSQL + Zod + JWT/bcryptjs + Vitest/Supertest.
- `mobile/` — App Flutter 3.24 / Dart 3.5 + Material 3 + Riverpod 2 + GoRouter 15 + Dio 5 + FlutterSecureStorage 9.
- `docs/` — Contrato API, arquitectura, matriz de cumplimiento y guía de defensa técnica.
- `postman/` — Colección Postman v2.1 lista para importar.
- `docker-compose.yml` — Orquestación local (`db` PostgreSQL 16 + `api` con migraciones y seeders automáticos).

## Invariantes de Dominio y Seguridad

- **Tablas físicas**: `usuarios`, `incidencias`, `incidencia_logs` con `deleted_at TIMESTAMP NULL` (`NULL` = registro activo).
- **RBAC aplicado en servidor**:
  - `USUARIO`: crea incidencias, consulta únicamente las suyas (`creado_por_id`), comenta en las suyas.
  - `TECNICO`: consulta únicamente las asignadas (`tecnico_asignado_id`), cambia estado (`ABIERTA → EN_PROCESO → RESUELTA`), registra diagnósticos, comenta.
  - `SUPERVISOR`: consulta tablero global y estadísticas, lista técnicos con carga activa, asigna/transfiere técnicos, ejecuta borrado lógico (`DELETE /incidencias/:id`), comenta.
- **Aislamiento**: acceder a una incidencia ajena o con `deleted_at IS NOT NULL` devuelve `404 NOT_FOUND`.
- **Auditoría transaccional**: toda mutación sobre `incidencias` registra su entrada en `incidencia_logs` dentro de `prisma.$transaction`.
- **Seguridad**: nunca guardar contraseñas en texto plano ni subir `.env` o secretos a Git.

## Comandos Frecuentes

### Backend (`cd backend`)
```bash
npm run typecheck        # tsc --noEmit (modo estricto)
npm run build            # prisma generate && tsc -p tsconfig.build.json
npm run db:migrate       # prisma migrate dev
npm run db:deploy        # prisma migrate deploy
npm run db:seed          # tsx prisma/seed.ts (idempotente)
npm test                 # vitest run (usa TEST_DATABASE_URL -> incidencias_test)
```

### Docker Local (raíz del repositorio)
```bash
docker-compose up --build -d
```

### Mobile (`cd mobile`)
```bash
flutter analyze --suppress-analytics
flutter test --suppress-analytics
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
flutter build apk --release --dart-define=API_BASE_URL=https://<railway-host>/api/v1
```
