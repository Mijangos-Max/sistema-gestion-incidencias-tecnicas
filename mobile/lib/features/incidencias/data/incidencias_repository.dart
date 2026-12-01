import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/core/network/dio_provider.dart';
import 'package:incidencias_app/features/incidencias/domain/estadisticas_tablero.dart';
import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/incidencia_log.dart';
import 'package:incidencias_app/features/incidencias/domain/paginated_result.dart';
import 'package:incidencias_app/features/incidencias/domain/prioridad.dart';
import 'package:incidencias_app/features/incidencias/domain/tecnico_carga.dart';

abstract class IncidenciasRepository {
  Future<PaginatedResult<Incidencia>> listarIncidencias({
    EstadoIncidencia? estado,
    Prioridad? prioridad,
    String? tecnicoId,
    bool sinAsignar = false,
    int page = 1,
    int limit = 20,
  });

  Future<Incidencia> crearIncidencia({
    required String titulo,
    required String descripcion,
    Prioridad prioridad = Prioridad.media,
  });

  Future<EstadisticasTablero> obtenerEstadisticas();

  Future<Incidencia> obtenerDetalle(String id);

  Future<List<IncidenciaLog>> obtenerLogs(String id);

  Future<IncidenciaLog> agregarComentario({
    required String incidenciaId,
    required String comentario,
  });

  Future<Incidencia> actualizarEstado({
    required String incidenciaId,
    required EstadoIncidencia nuevoEstado,
  });

  Future<Incidencia> registrarDiagnostico({
    required String incidenciaId,
    required String diagnostico,
  });

  Future<Incidencia> asignarTecnico({
    required String incidenciaId,
    required String tecnicoId,
  });

  Future<void> eliminarIncidencia(String incidenciaId);

  Future<List<TecnicoCarga>> listarTecnicosDisponibles();
}

class DioIncidenciasRepository implements IncidenciasRepository {
  const DioIncidenciasRepository(this._dio);

  final Dio _dio;

  @override
  Future<PaginatedResult<Incidencia>> listarIncidencias({
    EstadoIncidencia? estado,
    Prioridad? prioridad,
    String? tecnicoId,
    bool sinAsignar = false,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final queryParameters = <String, dynamic>{
        'page': page,
        'limit': limit,
        if (estado != null) 'estado': estado.apiValue,
        if (prioridad != null) 'prioridad': prioridad.apiValue,
        if (tecnicoId != null && tecnicoId.trim().isNotEmpty)
          'tecnicoId': tecnicoId.trim(),
        if (sinAsignar) 'sinAsignar': 'true',
      };

      final response = await _dio.get<Map<String, dynamic>>(
        '/incidencias',
        queryParameters: queryParameters,
      );

      final body = response.data;
      final rawList = body?['data'];
      final rawMeta = body?['meta'];

      if (rawList is! List<dynamic>) {
        throw const ApiException(
          message: 'Formato inesperado al consultar la lista de incidencias.',
        );
      }

      final items = rawList
          .whereType<Map<String, dynamic>>()
          .map(Incidencia.fromJson)
          .toList(growable: false);

      final meta = rawMeta is Map<String, dynamic>
          ? PaginationMeta.fromJson(rawMeta)
          : PaginationMeta(
              page: page,
              limit: limit,
              total: items.length,
              totalPages: 1,
            );

      return PaginatedResult<Incidencia>(items: items, meta: meta);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<Incidencia> crearIncidencia({
    required String titulo,
    required String descripcion,
    Prioridad prioridad = Prioridad.media,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/incidencias',
        data: <String, dynamic>{
          'titulo': titulo.trim(),
          'descripcion': descripcion.trim(),
          'prioridad': prioridad.apiValue,
        },
      );
      return Incidencia.fromJson(_extractDataMap(response.data));
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<EstadisticasTablero> obtenerEstadisticas() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/incidencias/estadisticas',
      );
      return EstadisticasTablero.fromJson(_extractDataMap(response.data));
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<Incidencia> obtenerDetalle(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/incidencias/$id',
      );
      return Incidencia.fromJson(_extractDataMap(response.data));
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<List<IncidenciaLog>> obtenerLogs(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/incidencias/$id/logs',
      );
      final rawList = _extractDataList(response.data);
      return rawList
          .whereType<Map<String, dynamic>>()
          .map(IncidenciaLog.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<IncidenciaLog> agregarComentario({
    required String incidenciaId,
    required String comentario,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/incidencias/$incidenciaId/comentarios',
        data: <String, dynamic>{
          'comentario': comentario.trim(),
        },
      );
      return IncidenciaLog.fromJson(_extractDataMap(response.data));
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<Incidencia> actualizarEstado({
    required String incidenciaId,
    required EstadoIncidencia nuevoEstado,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/incidencias/$incidenciaId/estado',
        data: <String, dynamic>{
          'estado': nuevoEstado.apiValue,
        },
      );
      return Incidencia.fromJson(_extractDataMap(response.data));
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<Incidencia> registrarDiagnostico({
    required String incidenciaId,
    required String diagnostico,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/incidencias/$incidenciaId/diagnostico',
        data: <String, dynamic>{
          'diagnostico': diagnostico.trim(),
        },
      );
      return Incidencia.fromJson(_extractDataMap(response.data));
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<Incidencia> asignarTecnico({
    required String incidenciaId,
    required String tecnicoId,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/incidencias/$incidenciaId/asignacion',
        data: <String, dynamic>{
          'tecnicoId': tecnicoId,
        },
      );
      return Incidencia.fromJson(_extractDataMap(response.data));
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<void> eliminarIncidencia(String incidenciaId) async {
    try {
      await _dio.delete<Map<String, dynamic>>('/incidencias/$incidenciaId');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<List<TecnicoCarga>> listarTecnicosDisponibles() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/usuarios/tecnicos',
      );
      final rawList = _extractDataList(response.data);
      return rawList
          .whereType<Map<String, dynamic>>()
          .map(TecnicoCarga.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  static Map<String, dynamic> _extractDataMap(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    throw const ApiException(
      message: 'Formato de respuesta inesperado del servidor.',
    );
  }

  static List<dynamic> _extractDataList(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is List<dynamic>) {
      return data;
    }
    throw const ApiException(
      message: 'Formato de lista inesperado del servidor.',
    );
  }
}

final incidenciasRepositoryProvider = Provider<IncidenciasRepository>((ref) {
  return DioIncidenciasRepository(ref.watch(dioProvider));
});
