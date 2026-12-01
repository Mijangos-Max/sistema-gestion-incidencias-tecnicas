# Arquitectura del Sistema y Modelo Relacional

## 1. Visión General

El sistema sigue una arquitectura cliente-servidor desacoplada en un monorepo limpio:

```mermaid
flowchart LR
  subgraph Mobile["App Móvil — Flutter 3 / Material 3"]
    UI["Presentation (Screens & Widgets)"]
    APP["Application (Riverpod Notifiers + GoRouter Guards)"]
    DOM["Domain (Entidades Inmutables & Contratos)"]
    DAT["Data (Dio Repositories + SecureTokenStorage)"]
    UI --> APP --> DOM
    APP --> DAT --> DOM
  end

  subgraph Cloud["Backend & Datos — Docker / Railway"]
    API["Express 5 + TypeScript Strict\nMiddlewares: Helmet, CORS, RateLimit, Auth JWT, RBAC, ErrorHandler"]
    SVC["Servicios de Dominio\nAislamiento por Rol + Máquina de Estados + Transacciones"]
    DB[("PostgreSQL 16\nusuarios · incidencias · incidencia_logs")]
    API --> SVC --> DB
  end

  DAT -- "HTTPS JSON /api/v1\nAuthorization: Bearer <JWT>" --> API
```

---

## 2. Arquitectura del Backend (`backend/`)

Se aplica una separación pragmática por módulos funcionales (`auth`, `incidencias`, `usuarios`, `health`) y capas de responsabilidad sin sobreingeniería:

1. **Configuración (`src/config/env.ts`)**: valida todas las variables de entorno con Zod al iniciar el proceso (*fail-fast*).
2. **Rutas y Middlewares (`*.routes.ts`, `src/middlewares/`)**:
   - `helmet`, `cors`, límite de tamaño JSON (`100kb`) y `express-rate-limit` en `/auth/login`.
   - `authenticate`: verifica firma y expiración del JWT (`HS256`) y consulta el usuario activo (`deleted_at IS NULL`) en PostgreSQL, garantizando revocación inmediata si un usuario es dado de baja o cambia de rol.
   - `authorize(...roles)`: aplica RBAC declarativo en el servidor devolviendo `403 FORBIDDEN`.
   - `errorHandler`: traduce `HttpError`, errores de validación Zod y errores Prisma a un contrato uniforme `{ error: { code, message, details? } }` sin filtrar trazas internas.
3. **Controladores (`*.controller.ts`)**: validan `params`, `query` y `body` con esquemas Zod y delegan al servicio.
4. **Servicios (`*.service.ts`)**: concentran las reglas de negocio:
   - **Aislamiento de datos en SQL (`visibilidadPorRol`)**: `USUARIO` solo accede a `creado_por_id = user.id`; `TECNICO` solo a `tecnico_asignado_id = user.id`; `SUPERVISOR` accede al tablero global. En todos los casos `deleted_at IS NULL`. Un recurso ajeno o eliminado responde `404 NOT_FOUND` para evitar enumeración de IDs.
   - **Máquina de estados operativa**: `ABIERTA → EN_PROCESO → RESUELTA`. Cualquier salto o retroceso devuelve `409 CONFLICT`, usando actualización condicional (`updateMany` verificando estado previo) para evitar condiciones de carrera.
   - **Trazabilidad transaccional (`prisma.$transaction`)**: toda creación, asignación, transferencia, cambio de estado, diagnóstico o borrado lógico escribe su registro correspondiente en `incidencia_logs` dentro de la misma transacción ACID.

---

## 3. Modelo Entidad-Relación (`PostgreSQL`)

```mermaid
erDiagram
  usuarios ||--o{ incidencias : "creado_por_id (RESTRICT)"
  usuarios ||--o{ incidencias : "tecnico_asignado_id (RESTRICT)"
  usuarios ||--o{ incidencia_logs : "usuario_id (RESTRICT)"
  incidencias ||--o{ incidencia_logs : "incidencia_id (RESTRICT)"

  usuarios {
    uuid id PK
    varchar(120) nombre
    varchar(160) email UK
    varchar(100) password_hash
    rol rol "USUARIO | TECNICO | SUPERVISOR"
    timestamp created_at
    timestamp updated_at
    timestamp deleted_at "NULL = activo"
  }

  incidencias {
    uuid id PK
    varchar(120) titulo
    text descripcion
    prioridad prioridad "BAJA | MEDIA | ALTA | CRITICA"
    estado_incidencia estado "ABIERTA | EN_PROCESO | RESUELTA"
    text diagnostico "NULLable"
    uuid creado_por_id FK
    uuid tecnico_asignado_id FK "NULLable"
    timestamp created_at
    timestamp updated_at
    timestamp deleted_at "NULL = activo (soft-delete)"
  }

  incidencia_logs {
    uuid id PK
    uuid incidencia_id FK
    uuid usuario_id FK
    accion_log accion "CREACION | COMENTARIO | ASIGNACION | TRANSFERENCIA | CAMBIO_ESTADO | DIAGNOSTICO | ELIMINACION"
    text descripcion
    estado_incidencia estado_anterior "NULLable"
    estado_incidencia estado_nuevo "NULLable"
    timestamp created_at
  }
```

### Decisiones Clave de Integridad y Borrado Lógico

- **Política `ON DELETE RESTRICT`**: ninguna fila padre (`usuarios`, `incidencias`) puede borrarse físicamente si posee historial asociado, reforzando a nivel motor de base de datos la regla de preservación histórica.
- **Borrado lógico (`deleted_at TIMESTAMP NULL`)**: al ejecutar `DELETE /api/v1/incidencias/:id`, el supervisor establece `deleted_at = NOW()` y registra simultáneamente un evento `ELIMINACION` en `incidencia_logs`. La incidencia deja de aparecer en listados, métricas y consultas de detalle, pero permanece auditable en base de datos junto con toda su bitácora.
- **Índices compuestos y selectivos**: índices sobre `creado_por_id`, `tecnico_asignado_id`, `estado`, `deleted_at` e `(incidencia_id, created_at)` para mantener lecturas rápidas por rol y ordenamiento cronológico de bitácoras.

---

## 4. Arquitectura Móvil (`mobile/`)

Organización *feature-first* con capas internas limpias:

- **`core/`**: `AppConfig` (`--dart-define=API_BASE_URL=...`), cliente `Dio` con interceptor `Bearer` y expiración `401`, `TokenStorage` sobre `FlutterSecureStorage`, `GoRouter` reactivo con `refreshListenable`, tema Material 3 claro/oscuro y widgets reutilizables de estado (`LoadingView`, `ErrorView`, `EmptyView`, `EstadoChip`, `PrioridadChip`, `ResponsiveBody`).
- **`features/auth/`**: restauración automática de sesión en `/splash` contra `GET /auth/me`, inicio/cierre de sesión y redirección reactiva según rol (`USUARIO`/`TECNICO → /incidencias`, `SUPERVISOR → /tablero`).
- **`features/incidencias/`**:
  - **USUARIO**: listado de reportes propios filtrable por estado, creación validada de tickets y vista de detalle con línea de tiempo de auditoría y envío de comentarios.
  - **TECNICO**: bandeja de tickets asignados, transición guiada del siguiente estado válido (`ABIERTA → EN_PROCESO → RESUELTA`), registro de diagnóstico técnico y comentarios.
  - **SUPERVISOR**: tablero global con tarjetas KPI (`/incidencias/estadisticas`), filtro de tickets sin asignar, hoja inferior de asignación/transferencia con carga activa por técnico (`/usuarios/tecnicos`) y borrado lógico con confirmación.
