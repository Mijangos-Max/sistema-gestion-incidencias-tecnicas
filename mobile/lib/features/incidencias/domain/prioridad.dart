enum Prioridad {
  baja('BAJA', 'Baja'),
  media('MEDIA', 'Media'),
  alta('ALTA', 'Alta'),
  critica('CRITICA', 'Crítica');

  const Prioridad(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static Prioridad fromApi(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final value in Prioridad.values) {
      if (value.apiValue == normalized) {
        return value;
      }
    }
    return Prioridad.media;
  }
}
