import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/prioridad.dart';

class IncidenciasFilter {
  const IncidenciasFilter({
    this.estado,
    this.prioridad,
    this.sinAsignar = false,
  });

  final EstadoIncidencia? estado;
  final Prioridad? prioridad;
  final bool sinAsignar;

  bool get hasActiveFilter =>
      estado != null || prioridad != null || sinAsignar;

  IncidenciasFilter copyWith({
    EstadoIncidencia? estado,
    bool clearEstado = false,
    Prioridad? prioridad,
    bool clearPrioridad = false,
    bool? sinAsignar,
  }) {
    return IncidenciasFilter(
      estado: clearEstado ? null : (estado ?? this.estado),
      prioridad: clearPrioridad ? null : (prioridad ?? this.prioridad),
      sinAsignar: sinAsignar ?? this.sinAsignar,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is IncidenciasFilter &&
        other.estado == estado &&
        other.prioridad == prioridad &&
        other.sinAsignar == sinAsignar;
  }

  @override
  int get hashCode => Object.hash(estado, prioridad, sinAsignar);
}

class IncidenciasFilterNotifier extends Notifier<IncidenciasFilter> {
  @override
  IncidenciasFilter build() => const IncidenciasFilter();

  void setEstado(EstadoIncidencia? estado) {
    state = IncidenciasFilter(
      estado: estado,
      prioridad: state.prioridad,
      sinAsignar: false,
    );
  }

  void setSinAsignar(bool value) {
    state = IncidenciasFilter(
      estado: value ? null : state.estado,
      prioridad: state.prioridad,
      sinAsignar: value,
    );
  }

  void setPrioridad(Prioridad? prioridad) {
    state = state.copyWith(
      prioridad: prioridad,
      clearPrioridad: prioridad == null,
    );
  }

  void clearAll() {
    state = const IncidenciasFilter();
  }
}

final incidenciasFilterProvider =
    NotifierProvider<IncidenciasFilterNotifier, IncidenciasFilter>(
  IncidenciasFilterNotifier.new,
);
