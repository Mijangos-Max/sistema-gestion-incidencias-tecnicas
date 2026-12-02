# Guía de Defensa Técnica para la Entrevista

Documento de apoyo para explicar y justificar cada decisión arquitectónica, de seguridad, testing y DevOps del **Sistema de Gestión de Incidencias Técnicas**.

---

## 1. Resumen Ejecutivo (Pitch de 60 segundos)

> *"Diseñé una solución end-to-end centrada en los cinco ejes de la rúbrica: en Flutter (30%) implementé una arquitectura feature-first por capas con Riverpod y `go_router` reactivo mediante `refreshListenable`, evitando reconstruir el router al cambiar la sesión; en el backend (25%) usé Express 5 con TypeScript estricto, validación con Zod y aislamiento de datos aplicado directamente en las consultas SQL de Prisma además del middleware RBAC; en la base de datos implementé `usuarios`, `incidencias` e `incidencia_logs` con claves foráneas `ON DELETE RESTRICT`, borrado lógico con `deleted_at TIMESTAMP NULL` y auditoría transaccional ACID; y en DevOps/QA (35%) entregué `docker-compose up --build` multi-stage sin root, migraciones y seeders idempotentes automáticos en Railway, y pruebas reales con Vitest/Supertest contra PostgreSQL y Flutter Test."*

---

## 2. Decisiones Clave y Por Qué Se Tomaron

### 2.1 Backend, Seguridad y Base de Datos

1. **¿Por qué aplicar RBAC en middleware Y aislamiento de datos en la cláusula `WHERE`?**
   - El middleware `authorize(Rol.SUPERVISOR)` bloquea de inmediato (`403 Forbidden`) a roles no autorizados en rutas exclusivas.
   - Sin embargo, en rutas compartidas (`GET /incidencias/:id`, `/logs`, `/comentarios`), el riesgo real es **BOLA / IDOR** (acceder al ticket de otro usuario adivinando su UUID). Por eso `visibilidadPorRol(user)` inyecta `creado_por_id = user.id` (para `USUARIO`), `tecnico_asignado_id = user.id` (para `TECNICO`) y `deleted_at IS NULL` directamente en PostgreSQL. Si el registro es ajeno o fue eliminado lógicamente, se responde `404 NOT_FOUND` para no revelar su existencia.

2. **¿Por qué verificar al usuario en base de datos dentro de `authenticate` y no confiar solo en el payload del JWT?**
   - Un JWT stateless puro sigue siendo válido hasta expirar aunque el empleado haya sido dado de baja (`deleted_at IS NOT NULL`) o su rol haya cambiado. Consultar `id, nombre, email, rol` con índice primario UUID toma sub-milisegundos y garantiza revocación inmediata y roles siempre actualizados.

3. **¿Cómo mitigaste enumeración de cuentas y ataques de fuerza bruta en `/auth/login`?**
   - Contraseñas con `bcryptjs` (factor de costo configurable, nunca texto plano ni expuestas en `select` de Prisma).
   - Cuando el email no existe, igual se ejecuta `bcrypt.compare` contra un `DUMMY_HASH` precalculado y se devuelve exactamente el mismo mensaje `401 Credenciales inválidas`, evitando enumeración por tiempo de respuesta (*timing side-channel*) o por mensaje.
   - `express-rate-limit` limita intentos por IP detrás de proxy inverso (`trust proxy = 1` en Railway/Docker).

4. **¿Cómo garantizas consistencia entre `incidencias` e `incidencia_logs` y evitas condiciones de carrera?**
   - Todas las mutaciones usan `prisma.$transaction(async (tx) => ...)`: si falla la escritura en `incidencia_logs`, se revierte el cambio en `incidencias`.
   - En cambios de estado y asignaciones se usa actualización condicional (`updateMany` verificando `estado` o `tecnicoAsignadoId` previo y `deletedAt: null`). Si dos peticiones concurrentes compiten, una actualiza `count = 1` y la segunda detecta `count = 0` devolviendo `409 CONFLICT` sin corromper la máquina de estados (`ABIERTA → EN_PROCESO → RESUELTA`).

5. **¿Por qué `ON DELETE RESTRICT` junto con `deleted_at TIMESTAMP NULL`?**
   - El borrado lógico exige trazabilidad histórica completa. Si alguien ejecutara por error un `DELETE` físico en SQL sobre una incidencia o un usuario con actividad, `ON DELETE RESTRICT` impide perder la bitácora `incidencia_logs` (a diferencia de `CASCADE`, que destruiría la auditoría).

---

### 2.2 Arquitectura Móvil en Flutter

1. **¿Por qué Riverpod 2 (`Notifier` / `AsyncNotifier`) sin generación de código?**
   - Separa limpiamente la presentación (`ConsumerWidget`) de los casos de uso y del acceso HTTP (`Dio`), facilita inyectar mocks limpios en `ProviderContainer` durante los tests unitarios y de widgets, y evita depender de `build_runner` para mantener compilaciones rápidas y predecibles.

2. **¿Cómo funciona el guard reactivo de `go_router` sin perder pila de navegación?**
   - Un error frecuente con Riverpod + `go_router` es hacer `ref.watch(authProvider)` dentro del `Provider<GoRouter>`, lo que recrea todo el `GoRouter` en cada cambio de estado.
   - Aquí el `GoRouter` se instancia una sola vez y usa `refreshListenable` conectado a un `ChangeNotifier` suscrito con `ref.listen(authControllerProvider, ...)`. Cuando el token expira (interceptor `401` de `Dio`) o el usuario inicia/cierra sesión, `go_router` reevalúa `redirect` de forma declarativa:
     - Sesión inicializando → `/splash`
     - No autenticado → `/login`
     - Autenticado → hogar según rol (`SUPERVISOR → /tablero`, `USUARIO`/`TECNICO → /incidencias`) y bloqueo de rutas cruzadas.

3. **¿Cómo se almacena el JWT y cómo se protege el tráfico?**
   - El token se guarda mediante `flutter_secure_storage` (EncryptedSharedPreferences / Keystore en Android con `minSdk = 23` y Keychain en iOS).
   - `usesCleartextTraffic="true"` existe únicamente en `android/app/src/debug/AndroidManifest.xml` para pruebas locales con `10.0.2.2`; el build `release` exige exclusivamente HTTPS contra Railway.

---

### 2.3 DevOps, Docker, Railway y Gestión de Secretos

1. **¿Cómo lograste que `docker-compose up --build` y Railway funcionen sin pasos manuales?**
   - El `Dockerfile` usa dos etapas sobre `node:22-bookworm-slim`: compila TypeScript y genera el cliente Prisma en `build`, poda dependencias de desarrollo, copia artefactos a `runtime` bajo el usuario sin privilegios `node`, y en el arranque ejecuta:
     `npx prisma migrate deploy && node dist/prisma/seed.js && exec node dist/src/server.js`
   - `prisma migrate deploy` aplica únicamente migraciones pendientes de forma segura para producción, el seeder usa `upsert` e IDs determinísticos (100% idempotente), y `exec` deja a Node como `PID 1` para capturar `SIGTERM` y cerrar conexiones Prisma limpiamente.

2. **¿Cómo manejaste la rotación de credenciales, invalidación de sesiones y pruebas en hardware real?**
   - Las cuentas de demostración en producción usan secretos independientes por rol (`SEED_PASSWORD_SUPERVISOR`, `SEED_PASSWORD_TECNICO`, `SEED_PASSWORD_USUARIO`) inyectados exclusivamente como variables cifradas de Railway (nunca en código ni en notas de release).
   - La rotación de `JWT_SECRET` invalida de forma inmediata todos los tokens emitidos previamente (`401`), forzando reautenticación limpia mediante el interceptor de `Dio` en Flutter sin requerir recompilar el APK.
   - El APK release `v1.0.0` fue validado en un dispositivo Android físico conectado únicamente por red celular contra la API HTTPS en Railway (ver [`docs/PRUEBAS_MANUALES.md`](./PRUEBAS_MANUALES.md)).

---

## 3. Posibles Preguntas Difíciles del Entrevistador y Respuestas

- **P: *"¿Qué cambiarías si el sistema escalara a 100,000 incidencias activas y notificaciones en tiempo real?"***
  - **R:** (1) Cambiaría la paginación *offset/limit* por paginación por cursor (`createdAt, id`) para mantener latencia constante en páginas profundas; (2) añadiría índices parciales en PostgreSQL (`WHERE deleted_at IS NULL`), ya que casi todas las lecturas filtran registros activos; (3) incorporaría *refresh tokens* rotativos de corta vida junto al *access token*; y (4) emitiría eventos desde el servicio hacia WebSockets/SSE o FCM para actualizar el tablero del supervisor y la bandeja del técnico en tiempo real.

- **P: *"¿Por qué pruebas de integración con Supertest contra PostgreSQL real en vez de mockear Prisma en el backend?"***
  - **R:** Mockear el ORM puede dar falsos positivos mientras fallan restricciones reales de PostgreSQL (claves foráneas `RESTRICT`, transacciones, filtros compuestos de `deleted_at` o tipos UUID). Al correr Vitest contra una base aislada `incidencias_test` con las mismas migraciones SQL de producción, verificamos de extremo a extremo rutas, Zod, JWT, RBAC y SQL real; mientras que en Flutter sí mockeamos repositorios para aislar transiciones de UI y guards determinísticamente.
