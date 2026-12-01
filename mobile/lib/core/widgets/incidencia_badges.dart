import 'package:flutter/material.dart';
import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/prioridad.dart';

class EstadoChip extends StatelessWidget {
  const EstadoChip({
    required this.estado,
    super.key,
    this.compact = false,
  });

  final EstadoIncidencia estado;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = _estadoStyle(estado, isDark: isDark);

    return Semantics(
      label: 'Estado: ${estado.label}',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: style.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              style.icon,
              size: compact ? 13 : 15,
              color: style.foreground,
            ),
            const SizedBox(width: 5),
            Text(
              estado.label,
              style: TextStyle(
                fontSize: compact ? 11.5 : 12.5,
                fontWeight: FontWeight.w600,
                color: style.foreground,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static _BadgePalette _estadoStyle(
    EstadoIncidencia estado, {
    required bool isDark,
  }) {
    switch (estado) {
      case EstadoIncidencia.abierta:
        return _BadgePalette(
          icon: Icons.inbox_rounded,
          foreground: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
          background: isDark ? const Color(0xFF1E3A8A).withOpacity(0.42) : const Color(0xFFDBEAFE),
          border: isDark ? const Color(0xFF3B82F6).withOpacity(0.55) : const Color(0xFF93C5FD),
        );
      case EstadoIncidencia.enProceso:
        return _BadgePalette(
          icon: Icons.handyman_outlined,
          foreground: isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E),
          background: isDark ? const Color(0xFF78350F).withOpacity(0.45) : const Color(0xFFFEF3C7),
          border: isDark ? const Color(0xFFF59E0B).withOpacity(0.55) : const Color(0xFFFCD34D),
        );
      case EstadoIncidencia.resuelta:
        return _BadgePalette(
          icon: Icons.check_circle_outline_rounded,
          foreground: isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534),
          background: isDark ? const Color(0xFF14532D).withOpacity(0.45) : const Color(0xFFDCFCE7),
          border: isDark ? const Color(0xFF22C55E).withOpacity(0.55) : const Color(0xFF86EFAC),
        );
    }
  }
}

class PrioridadChip extends StatelessWidget {
  const PrioridadChip({
    required this.prioridad,
    super.key,
    this.compact = false,
  });

  final Prioridad prioridad;
  final bool compact;

  static IconData iconFor(Prioridad prioridad) {
    switch (prioridad) {
      case Prioridad.baja:
        return Icons.keyboard_arrow_down_rounded;
      case Prioridad.media:
        return Icons.drag_handle_rounded;
      case Prioridad.alta:
        return Icons.keyboard_arrow_up_rounded;
      case Prioridad.critica:
        return Icons.warning_amber_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = _prioridadStyle(prioridad, isDark: isDark);

    return Semantics(
      label: 'Prioridad: ${prioridad.label}',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: style.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              style.icon,
              size: compact ? 13 : 15,
              color: style.foreground,
            ),
            const SizedBox(width: 4),
            Text(
              prioridad.label,
              style: TextStyle(
                fontSize: compact ? 11.5 : 12.5,
                fontWeight: FontWeight.w600,
                color: style.foreground,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static _BadgePalette _prioridadStyle(
    Prioridad prioridad, {
    required bool isDark,
  }) {
    switch (prioridad) {
      case Prioridad.baja:
        return _BadgePalette(
          icon: iconFor(Prioridad.baja),
          foreground: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
          background: isDark ? const Color(0xFF334155).withOpacity(0.45) : const Color(0xFFF1F5F9),
          border: isDark ? const Color(0xFF64748B).withOpacity(0.55) : const Color(0xFFCBD5E1),
        );
      case Prioridad.media:
        return _BadgePalette(
          icon: iconFor(Prioridad.media),
          foreground: isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1),
          background: isDark ? const Color(0xFF0C4A6E).withOpacity(0.45) : const Color(0xFFE0F2FE),
          border: isDark ? const Color(0xFF38BDF8).withOpacity(0.55) : const Color(0xFF7DD3FC),
        );
      case Prioridad.alta:
        return _BadgePalette(
          icon: iconFor(Prioridad.alta),
          foreground: isDark ? const Color(0xFFFDBA74) : const Color(0xFF9A3412),
          background: isDark ? const Color(0xFF7C2D12).withOpacity(0.45) : const Color(0xFFFFEDD5),
          border: isDark ? const Color(0xFFFB923C).withOpacity(0.55) : const Color(0xFFFDBA74),
        );
      case Prioridad.critica:
        return _BadgePalette(
          icon: iconFor(Prioridad.critica),
          foreground: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
          background: isDark ? const Color(0xFF7F1D1D).withOpacity(0.48) : const Color(0xFFFEE2E2),
          border: isDark ? const Color(0xFFF87171).withOpacity(0.6) : const Color(0xFFFCA5A5),
        );
    }
  }
}

class _BadgePalette {
  const _BadgePalette({
    required this.icon,
    required this.foreground,
    required this.background,
    required this.border,
  });

  final IconData icon;
  final Color foreground;
  final Color background;
  final Color border;
}
