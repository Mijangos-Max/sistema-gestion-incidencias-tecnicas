class EstadisticasTablero {
  const EstadisticasTablero({
    required this.total,
    required this.sinAsignar,
    required this.abiertas,
    required this.enProceso,
    required this.resueltas,
  });

  factory EstadisticasTablero.fromJson(Map<String, dynamic> json) {
    final porEstado = json['porEstado'];
    final estadoMap = porEstado is Map<String, dynamic>
        ? porEstado
        : const <String, dynamic>{};

    return EstadisticasTablero(
      total: _parseInt(json['total']),
      sinAsignar: _parseInt(json['sinAsignar']),
      abiertas: _parseInt(estadoMap['ABIERTA']),
      enProceso: _parseInt(estadoMap['EN_PROCESO']),
      resueltas: _parseInt(estadoMap['RESUELTA']),
    );
  }

  static int _parseInt(Object? raw) {
    if (raw is num) {
      return raw.toInt();
    }
    return int.tryParse(raw?.toString() ?? '0') ?? 0;
  }

  final int total;
  final int sinAsignar;
  final int abiertas;
  final int enProceso;
  final int resueltas;
}
