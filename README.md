# Sistema de Gestión de Incidencias Técnicas

Solución **Full Stack Móvil (End-to-End)** desarrollada con **Flutter 3 (Material 3, Riverpod, GoRouter)** y **Node.js 20+ / TypeScript estricto (Express 5, Prisma ORM, PostgreSQL 16, Zod, JWT + RBAC)**, orquestada localmente con **Docker Compose** y preparada para despliegue continuo en **Railway**.

---

## Enlaces y Entregables Principales

| Recurso | Ubicación / URL |
|---|---|
| **Repositorio en GitHub (Privado)** | https://github.com/Mijangos-Max/sistema-gestion-incidencias-tecnicas |
| **API Pública en Railway (HTTPS)** | https://api-production-4da70be6.up.railway.app/api/v1 |
| **Health Check Público** | https://api-production-4da70be6.up.railway.app/api/v1/health |
| **APK Android Release (`v1.0.0`)** | https://github.com/Mijangos-Max/sistema-gestion-incidencias-tecnicas/releases/tag/v1.0.0 (`mobile/build/app/outputs/flutter-apk/app-release.apk`) |
| **Colección Postman (v2.1)** | [`postman/incidencias-api.postman_collection.json`](./postman/incidencias-api.postman_collection.json) |
| **Contrato REST detallado** | [`docs/API.md`](./docs/API.md) |
| **Arquitectura y Modelo Relacional** | [`docs/ARQUITECTURA.md`](./docs/ARQUITECTURA.md) |
| **Matriz de Cumplimiento Oficial** | [`docs/MATRIZ_CUMPLIMIENTO.md`](./docs/MATRIZ_CUMPLIMIENTO.md) |
| **Pruebas Manuales en Dispositivo Físico** | [`docs/PRUEBAS_MANUALES.md`](./docs/PRUEBAS_MANUALES.md) |
| **Guía de Defensa Técnica** | [`docs/DEFENSA_TECNICA.md`](./docs/DEFENSA_TECNICA.md) |

---

## Credenciales de Prueba (Seeders Automáticos)

El seeder (`backend/prisma/seed.ts`) es **100% idempotente** y precarga automáticamente estos usuarios junto con 5 incidencias de ejemplo y su bitácora histórica.

> **Seguridad de credenciales**:
> - **Producción (Railway)**: cada rol utiliza una contraseña independiente configurada como secreto de entorno (`SEED_PASSWORD_SUPERVISOR`, `SEED_PASSWORD_TECNICO`, `SEED_PASSWORD_USUARIO`) y entregada **por canal privado** al equipo evaluador. Ninguna clave de producción se almacena en el repositorio.
> - **Desarrollo local (Docker / `.env`)**: utiliza el valor definido en `SEED_PASSWORD` dentro de `backend/.env` o `docker-compose.yml` (por defecto local: `LocalDev_Incidencias_2026!`).

| Perfil (Rol) | Nombre | Correo Electrónico | Contraseña | Alcance Principal |
|---|---|---|---|---|
| **SUPERVISOR** | Sofía Supervisora | `supervisor@incidencias.dev` | *(Entrega privada / `SEED_PASSWORD` en local)* | Tablero global, métricas, asignación/transferencia de técnicos y borrado lógico (`deleted_at`). |
| **TECNICO** | Tomás Técnico | `tecnico1@incidencias.dev` | *(Entrega privada / `SEED_PASSWORD` en local)* | Bandeja de incidencias asignadas, cambio de estado (`ABIERTA → EN_PROCESO → RESUELTA`) y diagnósticos. |
| **TECNICO** | Teresa Técnica | `tecnico2@incidencias.dev` | *(Entrega privada / `SEED_PASSWORD` en local)* | Bandeja de incidencias asignadas (útil para verificar aislamiento entre técnicos y transferencias). |
| **USUARIO** | Ana Usuaria | `usuario1@incidencias.dev` | *(Entrega privada / `SEED_PASSWORD` en local)* | Creación de tickets, consulta exclusiva de reportes propios y registro de notas/comentarios. |
| **USUARIO** | Luis Usuario | `usuario2@incidencias.dev` | *(Entrega privada / `SEED_PASSWORD` en local)* | Reportes propios (útil para verificar aislamiento entre usuarios). |

---

## Estructura del Repositorio

```text
.
├── backend/                  # API REST Node.js + TypeScript estricto + Express 5 + Prisma + Vitest
│   ├── prisma/               # schema.prisma, migraciones SQL versionadas y seed.ts idempotente
│   ├── src/                  # config/, lib/, middlewares/, modules/{auth,incidencias,usuarios,health}
│   ├── tests/                # Pruebas de integración Supertest contra PostgreSQL real
│   ├── Dockerfile            # Multi-stage (node:22-bookworm-slim, usuario no-root, healthcheck)
│   └── railway.json          # Configuración declarativa de build y healthcheck para Railway
├── mobile/                   # App Flutter 3 + Material 3 + Riverpod 2 + GoRouter 15 + Dio
│   ├── lib/
│   │   ├── core/             # AppConfig, Dio + interceptores JWT/401, SecureStorage, GoRouter, Tema M3
│   │   └── features/         # auth/ e incidencias/ separados en domain, data, application, presentation
│   └── test/                 # Tests unitarios Riverpod + Widget tests (guards reactivos y formularios)
├── docs/                     # Contrato API, arquitectura/ER, matriz de cumplimiento y defensa técnica
├── postman/                  # Colección Postman v2.1 con scripts automáticos de token y pruebas
├── docker-compose.yml        # Orquestación de un solo comando (PostgreSQL 16 + API)
├── CLAUDE.md                 # Guía técnica resumida para agentes/desarrolladores
└── PROGRESS.md               # Bitácora verificable de avance por fases
```

---

## Ejecución Local — Opción A: Con Docker Compose (Recomendada)

### Requisitos previos
- **Docker** y **Docker Compose** en ejecución.

### Levantar base de datos + API con un único comando

Desde la raíz del repositorio:

```bash
docker-compose up --build
```

Al iniciar:
1. Levanta **PostgreSQL 16** (`incidencias-db`) en el puerto `5432` y espera su `healthcheck`.
2. Construye la imagen multi-stage de la API (`incidencias-api`), ejecuta automáticamente `npx prisma migrate deploy` y `node dist/prisma/seed.js`, y expone el servidor en `http://localhost:3000`.

Verifica el estado:

```bash
curl http://localhost:3000/api/v1/health
```

Respuesta esperada (`200 OK`):

```json
{ "status": "ok", "database": "up", "uptime": 8.4, "timestamp": "..." }
```

Para detener los contenedores:

```bash
docker-compose down
```

---

## Ejecución Local — Opción B: Sin Docker (Node.js + PostgreSQL Nativo)

### Requisitos previos
- **Node.js 20.19+** (probado en Node.js 22 y 24).
- **PostgreSQL 14+** activo localmente con dos bases de datos creadas: `incidencias` (desarrollo) e `incidencias_test` (pruebas automatizadas).

### Pasos

1. Instalar dependencias y configurar variables de entorno:

   ```bash
   cd backend
   npm install
   cp .env.example .env
   ```

   Edita `backend/.env` ajustando `DATABASE_URL`, `TEST_DATABASE_URL` y un `JWT_SECRET` de al menos 32 caracteres:

   ```env
   NODE_ENV=development
   PORT=3000
   DATABASE_URL=postgresql://postgres:tu_password@localhost:5432/incidencias?schema=public
   TEST_DATABASE_URL=postgresql://postgres:tu_password@localhost:5432/incidencias_test?schema=public
   JWT_SECRET=genera-un-secreto-seguro-de-minimo-32-caracteres
   JWT_EXPIRES_IN=8h
   SEED_PASSWORD=LocalDev_Incidencias_2026!
   ```

2. Aplicar migraciones SQL y ejecutar seeders iniciales:

   ```bash
   npx prisma migrate deploy
   npm run db:seed
   ```

3. Iniciar la API en modo desarrollo (recarga en caliente):

   ```bash
   npm run dev
   ```

   O compilar y ejecutar en modo producción:

   ```bash
   npm run build
   npm start
   ```

---

## Ejecución de la Aplicación Móvil (Flutter)

### Requisitos previos
- **Flutter 3.24+ / Dart 3.5+** y un emulador Android, simulador iOS o dispositivo físico.

### Ejecutar conectada a Railway (Producción HTTPS) o Local

```bash
cd mobile
flutter pub get

# Por defecto conecta directamente a producción en Railway (HTTPS):
# https://api-production-4da70be6.up.railway.app/api/v1
flutter run

# Conectada a la API local en emulador Android (10.0.2.2 apunta al localhost del host):
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1

# Conectada a la API local en iOS Simulator / escritorio:
flutter run --dart-define=API_BASE_URL=http://localhost:3000/api/v1
```

### Compilar APK Release

```bash
cd mobile
flutter build apk --release --dart-define=API_BASE_URL=https://api-production-4da70be6.up.railway.app/api/v1
```

El artefacto instalable se genera en `mobile/build/app/outputs/flutter-apk/app-release.apk`.

---

## Pruebas Automatizadas y Análisis Estático (QA)

### Backend (Vitest + Supertest contra PostgreSQL real)

Con PostgreSQL activo (por ejemplo `docker-compose up -d db`):

```bash
cd backend
npm run typecheck   # Verificación TypeScript estricto (0 errores)
npm test            # 33 pruebas: JWT, 401, RBAC 403, aislamiento, estados, soft-delete y auditoría
```

### Frontend Móvil (Flutter Test + Análisis Estático)

```bash
cd mobile
flutter analyze
flutter test
```

---

## Despliegue en Railway (Configuración de Variables)

1. Crear un nuevo proyecto en [Railway](https://railway.com) y añadir un servicio **PostgreSQL**.
2. Añadir un servicio conectado al repositorio con **Root Directory** configurado en `backend` (Railway detecta `backend/railway.json` y `backend/Dockerfile`).
3. Definir las variables de entorno en el servicio API:
   - `DATABASE_URL`: `${{Postgres.DATABASE_URL}}`
   - `NODE_ENV`: `production`
   - `PORT`: `3000`
   - `JWT_SECRET`: *(cadena aleatoria criptográfica de >= 48 caracteres)*
   - `JWT_EXPIRES_IN`: `8h`
   - `SEED_PASSWORD_SUPERVISOR`: *(secreto independiente para el rol SUPERVISOR)*
   - `SEED_PASSWORD_TECNICO`: *(secreto independiente para el rol TECNICO)*
   - `SEED_PASSWORD_USUARIO`: *(secreto independiente para el rol USUARIO)*
   - Opcionales y **temporales** (solo durante un despliegue de rotación; eliminarlas y redesplegar después):
     - `SYNC_DEMO_PASSWORDS=true`: sincroniza los hashes bcrypt de las cuentas demo con los secretos actuales.
     - `RESTORE_DEMO_DATA=true`: restablece las 5 incidencias canónicas de demostración y su bitácora.
4. Generar dominio público HTTPS en **Settings → Networking → Generate Domain** y verificar `https://<dominio>.up.railway.app/api/v1/health`. En cada despliegue se aplican automáticamente las migraciones (`prisma migrate deploy`) y los seeders idempotentes.
