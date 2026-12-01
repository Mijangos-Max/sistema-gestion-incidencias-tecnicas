import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_list_notifier.dart';
import 'package:incidencias_app/features/incidencias/data/incidencias_repository.dart';
import 'package:incidencias_app/features/incidencias/domain/estadisticas_tablero.dart';
import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/incidencia_log.dart';
import 'package:incidencias_app/features/incidencias/domain/prioridad.dart';
import 'package:incidencias_app/features/incidencias/domain/tecnico_carga.dart';

final estadisticasTableroProvider =
    FutureProvider.autoDispose<EstadisticasTablero>((ref) {
  return ref.watch(incidenciasRepositoryProvider).obtenerEstadisticas();
});

final incidenciaDetalleProvider =
    FutureProvider.autoDispose.family<Incidencia, String>((ref, id) {
  return ref.watch(incidenciasRepositoryProvider).obtenerDetalle(id);
});

final incidenciaLogsProvider =
    FutureProvider.autoDispose.family<List<IncidenciaLog>, String>((ref, id) {
  return ref.watch(incidenciasRepositoryProvider).obtenerLogs(id);
});

final tecnicosDisponiblesProvider =
    FutureProvider.autoDispose<List<TecnicoCarga>>((ref) {
  return ref.watch(incidenciasRepositoryProvider).listarTecnicosDisponibles();
});

class IncidenciaActionsController {
  const IncidenciaActionsController(this._ref);

  final Ref _ref;

  IncidenciasRepository get _repository =>
      _ref.read(incidenciasRepositoryProvider);

  Future<Incidencia> crearIncidencia({
    required String titulo,
    required String descripcion,
    required Prioridad prioridad,
  }) async {
    final created = await _repository.crearIncidencia(
      titulo: titulo,
      descripcion: descripcion,
      prioridad: prioridad,
    );
    _ref
      ..invalidate(incidenciasListProvider)
      ..invalidate(estadisticasTableroProvider);
    return created;
  }

  Future<IncidenciaLog> agregarComentario({
    required String incidenciaId,
    required String comentario,
  }) async {
    final log = await _repository.agregarComentario(
      incidenciaId: incidenciaId,
      comentario: comentario,
    );
    _ref.invalidate(incidenciaLogsProvider(incidenciaId));
    return log;
  }

  Future<Incidencia> cambiarEstado({
    required String incidenciaId,
    required EstadoIncidencia nuevoEstado,
  }) async {
    final updated = await _repository.actualizarEstado(
      incidenciaId: incidenciaId,
      nuevoEstado: nuevoEstado,
    );
    _invalidateAllForIncidencia(incidenciaId);
    return updated;
  }

  Future<Incidencia> registrarDiagnostico({
    required String incidenciaId,
    required String diagnostico,
  }) async {
    final updated = await _repository.registrarDiagnostico(
      incidenciaId: incidenciaId,
      diagnostico: diagnostico,
    );
    _ref
      ..invalidate(incidenciaDetalleProvider(incidenciaId))
      ..invalidate(incidenciaLogsProvider(incidenciaId))
      ..invalidate(incidenciasListProvider);
    return updated;
  }

  Future<Incidencia> asignarTecnico({
    required String incidenciaId,
    required String tecnicoId,
  }) async {
    final updated = await _repository.asignarTecnico(
      incidenciaId: incidenciaId,
      tecnicoId: tecnicoId,
    );
    _invalidateAllForIncidencia(incidenciaId);
    return updated;
  }

  Future<void> eliminarIncidencia(String incidenciaId) async {
    await _repository.eliminarIncidencia(incidenciaId);
    _ref
      ..invalidate(incidenciasListProvider)
      ..invalidate(estadisticasTableroProvider)
      ..invalidate(tecnicosDisponiblesProvider);
  }

  void _invalidateAllForIncidencia(String incidenciaId) {
    _ref
      ..invalidate(incidenciaDetalleProvider(incidenciaId))
      ..invalidate(incidenciaLogsProvider(incidenciaId))
      ..invalidate(incidenciasListProvider)
      ..invalidate(estadisticasTableroProvider)
      ..invalidate(tecnicosDisponiblesProvider);
  }
}

final incidenciaActionsProvider = Provider<IncidenciaActionsController>((ref) {
  return IncidenciaActionsController(ref);
});
