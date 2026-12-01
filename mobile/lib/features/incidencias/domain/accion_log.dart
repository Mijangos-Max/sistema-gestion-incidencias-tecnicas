enum AccionLog {
  creacion('CREACION', 'Incidencia creada'),
  comentario('COMENTARIO', 'Comentario'),
  asignacion('ASIGNACION', 'Técnico asignado'),
  transferencia('TRANSFERENCIA', 'Transferencia de técnico'),
  cambioEstado('CAMBIO_ESTADO', 'Cambio de estado'),
  diagnostico('DIAGNOSTICO', 'Diagnóstico técnico'),
  eliminacion('ELIMINACION', 'Incidencia eliminada');

  const AccionLog(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static AccionLog fromApi(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final value in AccionLog.values) {
      if (value.apiValue == normalized) {
        return value;
      }
    }
    return AccionLog.comentario;
  }
}
