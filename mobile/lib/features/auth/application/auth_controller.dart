import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/core/network/dio_provider.dart';
import 'package:incidencias_app/core/storage/token_storage.dart';
import 'package:incidencias_app/features/auth/application/auth_state.dart';
import 'package:incidencias_app/features/auth/data/auth_repository.dart';

class AuthController extends Notifier<AuthState> {
  AuthController([this._seedState]);

  final AuthState? _seedState;
  Future<void>? _restoreFuture;

  @override
  AuthState build() {
    ref.listen<SessionExpirationSignal>(
      sessionExpirationProvider,
      (_, __) {
        unawaited(handleUnauthorized());
      },
    );

    if (_seedState != null) {
      return _seedState;
    }

    unawaited(Future<void>.microtask(restoreSession));
    return const AuthState.initializing();
  }

  Future<void> restoreSession() {
    final activeFuture = _restoreFuture;
    if (activeFuture != null) {
      return activeFuture;
    }
    final future = _performRestore();
    _restoreFuture = future;
    return future.whenComplete(() {
      if (identical(_restoreFuture, future)) {
        _restoreFuture = null;
      }
    });
  }

  Future<void> _performRestore() async {
    final tokenStorage = ref.read(tokenStorageProvider);
    final authRepository = ref.read(authRepositoryProvider);

    try {
      final token = await tokenStorage.readToken();
      if (token == null || token.trim().isEmpty) {
        state = const AuthState.unauthenticated();
        return;
      }

      final usuario = await authRepository.getMe();
      state = AuthState.authenticated(usuario);
    } on Object {
      await tokenStorage.clearToken();
      state = const AuthState.unauthenticated();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    final tokenStorage = ref.read(tokenStorageProvider);
    final authRepository = ref.read(authRepositoryProvider);

    state = const AuthState.unauthenticated(isLoading: true);

    try {
      final session = await authRepository.login(
        email: email,
        password: password,
      );
      await tokenStorage.saveToken(session.token);
      state = AuthState.authenticated(session.usuario);
      return true;
    } on ApiException catch (error) {
      state = AuthState.unauthenticated(
        isLoading: false,
        errorMessage: error.message,
      );
      return false;
    } on Object {
      state = const AuthState.unauthenticated(
        isLoading: false,
        errorMessage:
            'No se pudo iniciar sesión. Verifica tu conexión e inténtalo de nuevo.',
      );
      return false;
    }
  }

  Future<void> logout() async {
    final tokenStorage = ref.read(tokenStorageProvider);
    await tokenStorage.clearToken();
    state = const AuthState.unauthenticated();
  }

  Future<void> handleUnauthorized() async {
    if (state.isInitializing) {
      return;
    }
    final tokenStorage = ref.read(tokenStorageProvider);
    await tokenStorage.clearToken();
    if (state.isAuthenticated) {
      state = const AuthState.unauthenticated(
        errorMessage:
            'Tu sesión ha expirado. Por favor inicia sesión nuevamente.',
      );
    }
  }

  void clearError() {
    if (state.isUnauthenticated && state.errorMessage != null) {
      state = AuthState.unauthenticated(isLoading: state.isLoading);
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
