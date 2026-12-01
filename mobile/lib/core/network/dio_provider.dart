import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/core/config/app_config.dart';
import 'package:incidencias_app/core/storage/token_storage.dart';

class SessionExpirationSignal extends ChangeNotifier {
  int _count = 0;

  int get count => _count;

  void notifyExpired() {
    _count++;
    notifyListeners();
  }
}

final sessionExpirationProvider = Provider<SessionExpirationSignal>((ref) {
  final signal = SessionExpirationSignal();
  ref.onDispose(signal.dispose);
  return signal;
});

final dioProvider = Provider<Dio>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  final sessionExpiration = ref.watch(sessionExpirationProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      headers: const <String, String>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final isLoginEndpoint = _isLoginPath(options.path);
        if (!isLoginEndpoint) {
          final token = await tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }
        handler.next(options);
      },
      onError: (error, handler) {
        final statusCode = error.response?.statusCode;
        final isLoginEndpoint = _isLoginPath(error.requestOptions.path);
        if (statusCode == 401 && !isLoginEndpoint) {
          sessionExpiration.notifyExpired();
        }
        handler.next(error);
      },
    ),
  );

  ref.onDispose(dio.close);
  return dio;
});

bool _isLoginPath(String path) {
  final normalized = path.split('?').first;
  return normalized == '/auth/login' || normalized.endsWith('/auth/login');
}
