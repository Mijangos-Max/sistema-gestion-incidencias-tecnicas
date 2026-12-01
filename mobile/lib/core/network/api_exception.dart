import 'package:dio/dio.dart';

class ValidationFieldError {
  const ValidationFieldError({
    required this.path,
    required this.message,
  });

  factory ValidationFieldError.fromJson(Map<String, dynamic> json) {
    return ValidationFieldError(
      path: json['path']?.toString() ?? '',
      message: json['message']?.toString() ?? 'Valor inválido',
    );
  }

  final String path;
  final String message;
}

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.details = const <ValidationFieldError>[],
  });

  factory ApiException.fromDioException(DioException exception) {
    switch (exception.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message:
              'Tiempo de espera agotado al conectar con el servidor. Verifica tu conexión.',
          code: 'TIMEOUT',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          message:
              'No se pudo conectar con el servidor. Verifica tu conexión de red.',
          code: 'NETWORK_ERROR',
        );
      case DioExceptionType.cancel:
        return const ApiException(
          message: 'La solicitud fue cancelada.',
          code: 'CANCELLED',
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          message: 'No se pudo verificar el certificado de seguridad.',
          code: 'BAD_CERTIFICATE',
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        return _fromResponse(exception.response);
    }
  }

  static ApiException _fromResponse(Response<dynamic>? response) {
    final statusCode = response?.statusCode;
    final data = response?.data;

    if (data is Map<String, dynamic>) {
      final rawError = data['error'];
      if (rawError is Map<String, dynamic>) {
        final code = rawError['code']?.toString();
        final serverMessage = rawError['message']?.toString();
        final rawDetails = rawError['details'];
        final details = <ValidationFieldError>[];
        if (rawDetails is List<dynamic>) {
          for (final item in rawDetails) {
            if (item is Map<String, dynamic>) {
              details.add(ValidationFieldError.fromJson(item));
            }
          }
        }

        final message = _resolveMessage(
          statusCode: statusCode,
          code: code,
          serverMessage: serverMessage,
          details: details,
        );

        return ApiException(
          message: message,
          statusCode: statusCode,
          code: code,
          details: details,
        );
      }
    }

    return ApiException(
      message: _fallbackStatusMessage(statusCode),
      statusCode: statusCode,
    );
  }

  static String _resolveMessage({
    required int? statusCode,
    required String? code,
    required String? serverMessage,
    required List<ValidationFieldError> details,
  }) {
    if (details.isNotEmpty) {
      final firstDetail = details.first.message.trim();
      if (firstDetail.isNotEmpty) {
        return firstDetail;
      }
    }
    if (serverMessage != null && serverMessage.trim().isNotEmpty) {
      return serverMessage.trim();
    }
    if (code != null) {
      switch (code) {
        case 'VALIDATION_ERROR':
          return 'Datos de entrada inválidos. Revisa los campos del formulario.';
        case 'UNAUTHORIZED':
          return 'Credenciales inválidas o sesión expirada.';
        case 'FORBIDDEN':
          return 'No tienes permisos para realizar esta acción.';
        case 'NOT_FOUND':
          return 'La incidencia o recurso solicitado no está disponible.';
        case 'CONFLICT':
          return 'La operación entra en conflicto con el estado actual de la incidencia.';
        case 'TOO_MANY_REQUESTS':
          return 'Demasiados intentos seguidos. Espera un momento antes de volver a intentar.';
        case 'INTERNAL_ERROR':
          return 'Error interno del servidor. Intenta nuevamente más tarde.';
      }
    }
    return _fallbackStatusMessage(statusCode);
  }

  static String _fallbackStatusMessage(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Los datos enviados no son válidos.';
      case 401:
        return 'Sesión expirada o credenciales incorrectas.';
      case 403:
        return 'No tienes permisos para realizar esta acción.';
      case 404:
        return 'El recurso solicitado no existe o fue eliminado.';
      case 409:
        return 'La acción no es válida para el estado actual de la incidencia.';
      case 429:
        return 'Demasiadas solicitudes. Intenta nuevamente en unos minutos.';
      default:
        if (statusCode != null && statusCode >= 500) {
          return 'El servidor no está disponible temporalmente. Intenta más tarde.';
        }
        return 'Ocurrió un error inesperado al comunicarse con el servidor.';
    }
  }

  final String message;
  final int? statusCode;
  final String? code;
  final List<ValidationFieldError> details;

  bool get isUnauthorized => statusCode == 401 || code == 'UNAUTHORIZED';

  @override
  String toString() => message;
}
