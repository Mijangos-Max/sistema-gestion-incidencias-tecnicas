enum EstadoIncidencia {
  abierta('ABIERTA', 'Abierta'),
  enProceso('EN_PROCESO', 'En proceso'),
  resuelta('RESUELTA', 'Resuelta');

  const EstadoIncidencia(this.apiValue, this.label);

  final String apiValue;
  final String label;

  EstadoIncidencia? get nextAllowedTransition {
    switch (this) {
      case EstadoIncidencia.abierta:
        return EstadoIncidencia.enProceso;
      case EstadoIncidencia.enProceso:
        return EstadoIncidencia.resuelta;
      case EstadoIncidencia.resuelta:
        return null;
    }
  }

  String? get nextTransitionActionLabel {
    switch (this) {
      case EstadoIncidencia.abierta:
        return 'Iniciar atención';
      case EstadoIncidencia.enProceso:
        return 'Marcar como resuelta';
      case EstadoIncidencia.resuelta:
        return null;
    }
  }

  static EstadoIncidencia fromApi(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final value in EstadoIncidencia.values) {
      if (value.apiValue == normalized) {
        return value;
      }
    }
    return EstadoIncidencia.abierta;
  }

  static EstadoIncidencia? tryFromApi(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final normalized = raw.trim().toUpperCase();
    for (final value in EstadoIncidencia.values) {
      if (value.apiValue == normalized) {
        return value;
      }
    }
    return null;
  }
}
