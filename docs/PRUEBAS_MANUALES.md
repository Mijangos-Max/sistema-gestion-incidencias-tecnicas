# Registro de Pruebas Manuales en Dispositivo Físico (`v1.0.0`)

- **Fecha de ejecución**: 1 de diciembre de 2026
- **Artefacto probado**: `app-release.apk` (`v1.0.0`, `SHA-256: 651ddfc67140f6213c047ab76ac16ca0b18ec70264f5f02697955bfb1a9539ba`)
- **Entorno de ejecución**: Dispositivo Android físico conectado exclusivamente mediante red de datos móviles (sin red local ni emulador)
- **Backend utilizado**: API de producción desplegada en Railway bajo HTTPS (`https://api-production-4da70be6.up.railway.app/api/v1`) con PostgreSQL gestionado

---

## Casos Verificados y Resultados Reales

| # | Flujo / Caso de Prueba | Perfil Involucrado | Resultado |
|---:|---|---|---|
| 1 | Instalación y ejecución de la aplicación desde el APK release `v1.0.0` | General | Aprobado |
| 2 | Inicio de sesión contra Railway HTTPS con los tres perfiles (`SUPERVISOR`, `TECNICO`, `USUARIO`) | Todos | Aprobado |
| 3 | Visualización del tablero global de incidencias y métricas | `SUPERVISOR` | Aprobado |
| 4 | Asignación de incidencia existente a la técnica Teresa (`tecnico2@incidencias.dev`) | `SUPERVISOR` | Aprobado |
| 5 | Recepción y visualización de la incidencia asignada en la bandeja del técnico | `TECNICO` | Aprobado |
| 6 | Actualización de estado operativo a **En proceso** (`EN_PROCESO`) | `TECNICO` | Aprobado |
| 7 | Registro y visualización del diagnóstico técnico en el detalle de la incidencia | `TECNICO` | Aprobado |
| 8 | Envío de comentario de seguimiento y visualización en la bitácora | `TECNICO` / `USUARIO` | Aprobado |
| 9 | Actualización de estado operativo a **Resuelta** (`RESUELTA`) | `TECNICO` | Aprobado |
| 10 | Confirmación del estado actualizado (`RESUELTA`) desde el tablero del supervisor | `SUPERVISOR` | Aprobado |
| 11 | Creación de una nueva incidencia desde la aplicación móvil | `USUARIO` | Aprobado |
| 12 | Visualización de la nueva incidencia creada en el tablero global | `SUPERVISOR` | Aprobado |
| 13 | Eliminación (borrado lógico `deleted_at`) de la incidencia de prueba | `SUPERVISOR` | Aprobado |
| 14 | Confirmación de que el contador activo del tablero regresó a las 5 incidencias originales | `SUPERVISOR` | Aprobado |

---

## Acciones Posteriores a la Prueba

1. Se restableció de forma transaccional el estado inicial de las 5 incidencias de demostración en PostgreSQL de Railway (`ABIERTA: 3`, `EN_PROCESO: 1`, `RESUELTA: 1`, `sinAsignar: 2`, `total: 5`) mediante un despliegue único con `RESTORE_DEMO_DATA=true`, sin eliminar la base de datos ni alterar el esquema. La bitácora de esas 5 incidencias se regeneró en su forma canónica; la incidencia de prueba creada en el caso 11 permanece con borrado lógico.
2. Se rotaron las contraseñas de las cuentas de demostración con secretos independientes por rol (`SEED_PASSWORD_SUPERVISOR`, `SEED_PASSWORD_TECNICO`, `SEED_PASSWORD_USUARIO`, aplicados con `SYNC_DEMO_PASSWORDS=true`) y se renovó `JWT_SECRET` para invalidar las sesiones emitidas previamente. Las variables temporales se eliminaron después del despliegue.
3. Verificación posterior contra producción: la contraseña anterior devuelve `401` en las 5 cuentas, las nuevas devuelven `200`, y `/api/v1/incidencias/estadisticas` reporta el estado canónico. Las nuevas credenciales se entregan únicamente por canal privado al equipo evaluador.
