import 'package:flutter/material.dart';
import 'package:incidencias_app/core/utils/date_formatter.dart';
import 'package:incidencias_app/core/widgets/incidencia_badges.dart';
import 'package:incidencias_app/features/incidencias/domain/incidencia.dart';

class IncidenciaCard extends StatelessWidget {
  const IncidenciaCard({
    required this.incidencia,
    required this.onTap,
    super.key,
    this.showCreator = true,
  });

  final Incidencia incidencia;
  final VoidCallback onTap;
  final bool showCreator;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tecnico = incidencia.tecnicoAsignado;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  EstadoChip(estado: incidencia.estado, compact: true),
                  PrioridadChip(prioridad: incidencia.prioridad, compact: true),
                  Text(
                    DateFormatter.formatDateTime(incidencia.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                incidencia.titulo,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                incidencia.descripcion,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        tecnico != null
                            ? Icons.engineering_outlined
                            : Icons.person_off_outlined,
                        size: 16,
                        color: tecnico != null
                            ? colorScheme.primary
                            : colorScheme.error,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          tecnico != null ? tecnico.nombre : 'Sin asignar',
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tecnico != null
                                ? colorScheme.onSurface
                                : colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (showCreator)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.person_outline_rounded,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            incidencia.creadoPor.nombre,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
