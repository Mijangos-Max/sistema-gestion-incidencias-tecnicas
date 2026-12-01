-- CreateEnum
CREATE TYPE "rol" AS ENUM ('USUARIO', 'TECNICO', 'SUPERVISOR');

-- CreateEnum
CREATE TYPE "prioridad" AS ENUM ('BAJA', 'MEDIA', 'ALTA', 'CRITICA');

-- CreateEnum
CREATE TYPE "estado_incidencia" AS ENUM ('ABIERTA', 'EN_PROCESO', 'RESUELTA');

-- CreateEnum
CREATE TYPE "accion_log" AS ENUM ('CREACION', 'COMENTARIO', 'ASIGNACION', 'TRANSFERENCIA', 'CAMBIO_ESTADO', 'DIAGNOSTICO', 'ELIMINACION');

-- CreateTable
CREATE TABLE "usuarios" (
    "id" UUID NOT NULL,
    "nombre" VARCHAR(120) NOT NULL,
    "email" VARCHAR(160) NOT NULL,
    "password_hash" VARCHAR(100) NOT NULL,
    "rol" "rol" NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,
    "deleted_at" TIMESTAMP(3),

    CONSTRAINT "usuarios_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "incidencias" (
    "id" UUID NOT NULL,
    "titulo" VARCHAR(120) NOT NULL,
    "descripcion" TEXT NOT NULL,
    "prioridad" "prioridad" NOT NULL DEFAULT 'MEDIA',
    "estado" "estado_incidencia" NOT NULL DEFAULT 'ABIERTA',
    "diagnostico" TEXT,
    "creado_por_id" UUID NOT NULL,
    "tecnico_asignado_id" UUID,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,
    "deleted_at" TIMESTAMP(3),

    CONSTRAINT "incidencias_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "incidencia_logs" (
    "id" UUID NOT NULL,
    "incidencia_id" UUID NOT NULL,
    "usuario_id" UUID NOT NULL,
    "accion" "accion_log" NOT NULL,
    "descripcion" TEXT NOT NULL,
    "estado_anterior" "estado_incidencia",
    "estado_nuevo" "estado_incidencia",
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "incidencia_logs_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "usuarios_email_key" ON "usuarios"("email");

-- CreateIndex
CREATE INDEX "usuarios_rol_idx" ON "usuarios"("rol");

-- CreateIndex
CREATE INDEX "incidencias_creado_por_id_idx" ON "incidencias"("creado_por_id");

-- CreateIndex
CREATE INDEX "incidencias_tecnico_asignado_id_idx" ON "incidencias"("tecnico_asignado_id");

-- CreateIndex
CREATE INDEX "incidencias_estado_idx" ON "incidencias"("estado");

-- CreateIndex
CREATE INDEX "incidencias_deleted_at_idx" ON "incidencias"("deleted_at");

-- CreateIndex
CREATE INDEX "incidencia_logs_incidencia_id_created_at_idx" ON "incidencia_logs"("incidencia_id", "created_at");

-- CreateIndex
CREATE INDEX "incidencia_logs_usuario_id_idx" ON "incidencia_logs"("usuario_id");

-- AddForeignKey
ALTER TABLE "incidencias" ADD CONSTRAINT "incidencias_creado_por_id_fkey" FOREIGN KEY ("creado_por_id") REFERENCES "usuarios"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "incidencias" ADD CONSTRAINT "incidencias_tecnico_asignado_id_fkey" FOREIGN KEY ("tecnico_asignado_id") REFERENCES "usuarios"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "incidencia_logs" ADD CONSTRAINT "incidencia_logs_incidencia_id_fkey" FOREIGN KEY ("incidencia_id") REFERENCES "incidencias"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "incidencia_logs" ADD CONSTRAINT "incidencia_logs_usuario_id_fkey" FOREIGN KEY ("usuario_id") REFERENCES "usuarios"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
