# Contrato REST — API de Gestión de Incidencias

Base URL: `{HOST}/api/v1` · Formato: JSON (UTF-8) · Autenticación: `Authorization: Bearer <JWT>`

## Convenciones

- Fechas en ISO-8601 UTC (`2026-12-01T17:00:00.000Z`).
- IDs: UUID v4.
- Respuestas exitosas: `{ "data": ... }` (las listas paginadas incluyen `meta`).
- Errores: siempre con la misma forma:

```json
{ "error": { "code": "VALIDATION_ERROR", "message": "Datos de entrada inválidos", "details": [{ "path": "titulo", "message": "..." }] } }
```

| HTTP | `code` | Cuándo |
|---|---|---|
| 400 | `VALIDATION_ERROR` | Body / query / params inválidos (Zod) |
| 401 | `UNAUTHORIZED` | Sin token, token inválido/expirado, credenciales incorrectas |
| 403 | `FORBIDDEN` | Rol sin permiso para el endpoint (RBAC) |
| 404 | `NOT_FOUND` | Recurso inexistente, eliminado lógicamente **o ajeno** (no se revela su existencia) |
| 409 | `CONFLICT` | Transición de estado inválida, reasignación al mismo técnico, operación sobre incidencia resuelta |
| 429 | `TOO_MANY_REQUESTS` | Límite de intentos de login |
| 500 | `INTERNAL_ERROR` | Error no controlado (sin filtrar detalles internos) |

## Enumeraciones

- `Rol`: `USUARIO` · `TECNICO` · `SUPERVISOR`
- `Prioridad`: `BAJA` · `MEDIA` · `ALTA` · `CRITICA`
- `EstadoIncidencia`: `ABIERTA` · `EN_PROCESO` · `RESUELTA`
- `AccionLog`: `CREACION` · `COMENTARIO` · `ASIGNACION` · `TRANSFERENCIA` · `CAMBIO_ESTADO` · `DIAGNOSTICO` · `ELIMINACION`

Transiciones de estado permitidas (solo el técnico asignado): `ABIERTA → EN_PROCESO → RESUELTA`. Cualquier otra → `409`.

## Modelos de respuesta

```jsonc
// Usuario
{ "id": "uuid", "nombre": "Ana Usuario", "email": "usuario1@incidencias.dev", "rol": "USUARIO", "createdAt": "..." }

// UsuarioResumen (embebido)
{ "id": "uuid", "nombre": "Ana Usuario", "email": "usuario1@incidencias.dev" }

// Incidencia
{
  "id": "uuid",
  "titulo": "No enciende el monitor",
  "descripcion": "El monitor del puesto 12 no enciende desde esta mañana",
  "prioridad": "ALTA",
  "estado": "ABIERTA",
  "diagnostico": null,                 // string | null
  "creadoPor": { UsuarioResumen },
  "tecnicoAsignado": null,             // UsuarioResumen | null
  "createdAt": "...",
  "updatedAt": "..."
}

// IncidenciaLog (bitácora / línea de tiempo)
{
  "id": "uuid",
  "accion": "CAMBIO_ESTADO",
  "descripcion": "Estado cambiado de ABIERTA a EN_PROCESO",
  "estadoAnterior": "ABIERTA",         // string | null
  "estadoNuevo": "EN_PROCESO",         // string | null
  "usuario": { "id": "uuid", "nombre": "Tomás Técnico", "rol": "TECNICO" },
  "createdAt": "..."
}
```

## Endpoints

| Método | Ruta | Roles | Descripción |
|---|---|---|---|
| GET | `/health` | Público | Estado de la API y de la base de datos |
| POST | `/auth/login` | Público | Inicia sesión y emite JWT |
| GET | `/auth/me` | Autenticado | Perfil del usuario del token |
| GET | `/incidencias` | Autenticado | Lista con alcance por rol (ver abajo) |
| POST | `/incidencias` | USUARIO | Crea una incidencia |
| GET | `/incidencias/estadisticas` | SUPERVISOR | Contadores del tablero global |
| GET | `/incidencias/:id` | Autenticado + visibilidad | Detalle |
| GET | `/incidencias/:id/logs` | Autenticado + visibilidad | Bitácora cronológica (comentarios + auditoría) |
| POST | `/incidencias/:id/comentarios` | Autenticado + visibilidad | Agrega nota/comentario |
| PATCH | `/incidencias/:id/estado` | TECNICO (asignado) | Actualiza estado operativo |
| PATCH | `/incidencias/:id/diagnostico` | TECNICO (asignado) | Registra diagnóstico |
| PATCH | `/incidencias/:id/asignacion` | SUPERVISOR | Asigna o transfiere técnico |
| DELETE | `/incidencias/:id` | SUPERVISOR | Borrado lógico (`deleted_at`) |
| GET | `/usuarios/tecnicos` | SUPERVISOR | Técnicos activos con carga de trabajo |

**Visibilidad** (aislamiento de datos, aplicado en la consulta SQL):
- `USUARIO`: solo incidencias donde `creado_por_id = yo`.
- `TECNICO`: solo incidencias donde `tecnico_asignado_id = yo`.
- `SUPERVISOR`: todas.
- En todos los casos se excluyen las filas con `deleted_at IS NOT NULL`.

### GET /health → 200
```json
{ "status": "ok", "database": "up", "uptime": 12.3, "timestamp": "..." }
```
Si la base de datos no responde: `503` con `"status": "error", "database": "down"`.

### POST /auth/login
Body: `{ "email": "usuario1@incidencias.dev", "password": "<contraseña_del_usuario>" }`
- 200 → `{ "data": { "token": "<jwt>", "usuario": Usuario } }`
- 401 → credenciales inválidas (mismo mensaje para email inexistente o contraseña incorrecta).

JWT HS256, payload `{ sub, rol }`, expira en `JWT_EXPIRES_IN` (por defecto `8h`).

### GET /auth/me → 200 `{ "data": Usuario }`

### GET /incidencias
Query (todos opcionales): `estado`, `prioridad`, `tecnicoId` (solo SUPERVISOR), `sinAsignar=true` (solo SUPERVISOR), `page` (≥1, def. 1), `limit` (1–100, def. 20).
Orden: `createdAt` descendente.
```json
{ "data": [Incidencia], "meta": { "page": 1, "limit": 20, "total": 42, "totalPages": 3 } }
```

### POST /incidencias (USUARIO) → 201 `{ "data": Incidencia }`
Body: `{ "titulo": string 5..120, "descripcion": string 10..2000, "prioridad"?: Prioridad (def. MEDIA) }`
Registra log `CREACION` en la misma transacción.

### GET /incidencias/estadisticas (SUPERVISOR) → 200
```json
{ "data": { "total": 10, "sinAsignar": 3, "porEstado": { "ABIERTA": 5, "EN_PROCESO": 3, "RESUELTA": 2 } } }
```

### GET /incidencias/:id → 200 `{ "data": Incidencia }` · 404 si no existe / eliminada / ajena

### GET /incidencias/:id/logs → 200 `{ "data": [IncidenciaLog] }` (orden ascendente por fecha)

### POST /incidencias/:id/comentarios → 201 `{ "data": IncidenciaLog }`
Body: `{ "comentario": string 1..1000 }` → log `COMENTARIO`.

### PATCH /incidencias/:id/estado (TECNICO asignado) → 200 `{ "data": Incidencia }`
Body: `{ "estado": "EN_PROCESO" | "RESUELTA" }` → log `CAMBIO_ESTADO` (transacción). 409 si la transición no es válida.

### PATCH /incidencias/:id/diagnostico (TECNICO asignado) → 200 `{ "data": Incidencia }`
Body: `{ "diagnostico": string 5..2000 }` → actualiza `diagnostico` + log `DIAGNOSTICO` (transacción).

### PATCH /incidencias/:id/asignacion (SUPERVISOR) → 200 `{ "data": Incidencia }`
Body: `{ "tecnicoId": "uuid" }`
- Sin técnico previo → log `ASIGNACION`; con técnico previo distinto → log `TRANSFERENCIA`.
- 400 si el usuario indicado no es TECNICO activo · 404 si no existe · 409 si ya está asignado a ese técnico o la incidencia está `RESUELTA`.

### DELETE /incidencias/:id (SUPERVISOR) → 200
```json
{ "data": { "id": "uuid", "deletedAt": "..." } }
```
Marca `deleted_at = now()` y registra log `ELIMINACION` en la misma transacción. Los logs se conservan.

### GET /usuarios/tecnicos (SUPERVISOR) → 200
```json
{ "data": [{ "id": "uuid", "nombre": "Tomás Técnico", "email": "tecnico1@incidencias.dev", "incidenciasActivas": 2 }] }
```
`incidenciasActivas` = asignadas, no eliminadas y con estado distinto de `RESUELTA`.
