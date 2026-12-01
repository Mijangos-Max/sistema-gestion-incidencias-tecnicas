import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/core/network/dio_provider.dart';
import 'package:incidencias_app/features/auth/domain/usuario.dart';

class LoginSession {
  const LoginSession({
    required this.token,
    required this.usuario,
  });

  final String token;
  final Usuario usuario;
}

abstract class AuthRepository {
  Future<LoginSession> login({
    required String email,
    required String password,
  });

  Future<Usuario> getMe();
}

class DioAuthRepository implements AuthRepository {
  const DioAuthRepository(this._dio);

  final Dio _dio;

  @override
  Future<LoginSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: <String, dynamic>{
          'email': email.trim(),
          'password': password,
        },
      );
      final payload = _extractDataMap(response.data);
      final token = payload['token']?.toString() ?? '';
      final rawUsuario = payload['usuario'];
      if (token.isEmpty || rawUsuario is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Respuesta de autenticación inválida del servidor.',
        );
      }
      return LoginSession(
        token: token,
        usuario: Usuario.fromJson(rawUsuario),
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<Usuario> getMe() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/auth/me');
      final payload = _extractDataMap(response.data);
      return Usuario.fromJson(payload);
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
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return DioAuthRepository(ref.watch(dioProvider));
});
