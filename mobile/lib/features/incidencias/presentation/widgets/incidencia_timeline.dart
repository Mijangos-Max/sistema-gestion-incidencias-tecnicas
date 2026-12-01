import 'package:flutter/material.dart';
import 'package:incidencias_app/core/utils/date_formatter.dart';
import 'package:incidencias_app/core/widgets/incidencia_badges.dart';
import 'package:incidencias_app/features/incidencias/domain/accion_log.dart';
import 'package:incidencias_app/features/incidencias/domain/incidencia_log.dart';

class IncidenciaTimeline extends StatelessWidget {
  const IncidenciaTimeline({
    required this.logs,
    super.key,
  });

  final List<IncidenciaLog> logs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (logs.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.history_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Aún no hay movimientos registrados en la bitácora.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: <Widget>[
        for (int index = 0; index < logs.length; index++)
          _TimelineEntry(
            log: logs[index],
            isLast: index == logs.length - 1,
          ),
      ],
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({
    required this.log,
    required this.isLast,
  });

  final IncidenciaLog log;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final visual = _visualFor(log.accion, colorScheme);
    final isComment = log.accion == AccionLog.comentario;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 36,
            child: Column(
              children: <Widget>[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: visual.background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    visual.icon,
                    size: 17,
                    color: visual.foreground,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: colorScheme.outlineVariant.withOpacity(0.7),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 4 : 14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isComment
                      ? colorScheme.primaryContainer.withOpacity(0.28)
                      : colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isComment
                        ? colorScheme.primary.withOpacity(0.3)
                        : colorScheme.outlineVariant.withOpacity(0.65),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          log.usuario.nombre,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            log.usuario.rol.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '· ${log.accion.label}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: visual.foreground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormatter.formatDateTime(log.createdAt),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (log.estadoAnterior != null &&
                        log.estadoNuevo != null) ...<Widget>[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          EstadoChip(
                            estado: log.estadoAnterior!,
                            compact: true,
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          EstadoChip(
                            estado: log.estadoNuevo!,
                            compact: true,
                          ),
                        ],
                      ),
                    ],
                    if (log.descripcion.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        log.descripcion,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.38,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static _TimelineVisual _visualFor(AccionLog accion, ColorScheme scheme) {
    switch (accion) {
      case AccionLog.creacion:
        return _TimelineVisual(
          icon: Icons.add_circle_outline_rounded,
          foreground: scheme.primary,
          background: scheme.primaryContainer,
        );
      case AccionLog.comentario:
        return _TimelineVisual(
          icon: Icons.chat_bubble_outline_rounded,
          foreground: scheme.primary,
          background: scheme.primaryContainer,
        );
      case AccionLog.asignacion:
        return _TimelineVisual(
          icon: Icons.person_add_alt_1_outlined,
          foreground: scheme.tertiary,
          background: scheme.tertiaryContainer,
        );
      case AccionLog.transferencia:
        return _TimelineVisual(
          icon: Icons.swap_horiz_rounded,
          foreground: scheme.tertiary,
          background: scheme.tertiaryContainer,
        );
      case AccionLog.cambioEstado:
        return _TimelineVisual(
          icon: Icons.sync_alt_rounded,
          foreground: scheme.secondary,
          background: scheme.secondaryContainer,
        );
      case AccionLog.diagnostico:
        return _TimelineVisual(
          icon: Icons.assignment_turned_in_outlined,
          foreground: scheme.primary,
          background: scheme.primaryContainer,
        );
      case AccionLog.eliminacion:
        return _TimelineVisual(
          icon: Icons.delete_outline_rounded,
          foreground: scheme.error,
          background: scheme.errorContainer,
        );
    }
  }
}

class _TimelineVisual {
  const _TimelineVisual({
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final IconData icon;
  final Color foreground;
  final Color background;
}
