import 'package:incidencias_app/features/auth/domain/usuario.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  authenticated,
}

class AuthState {
  const AuthState({
    required this.status,
    this.usuario,
    this.isLoading = false,
    this.errorMessage,
  });

  const AuthState.initializing()
      : status = AuthStatus.initializing,
        usuario = null,
        isLoading = true,
        errorMessage = null;

  const AuthState.unauthenticated({
    this.isLoading = false,
    this.errorMessage,
  })  : status = AuthStatus.unauthenticated,
        usuario = null;

  const AuthState.authenticated(Usuario this.usuario)
      : status = AuthStatus.authenticated,
        isLoading = false,
        errorMessage = null;

  final AuthStatus status;
  final Usuario? usuario;
  final bool isLoading;
  final String? errorMessage;

  bool get isInitializing => status == AuthStatus.initializing;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated && usuario != null;
  bool get isUnauthenticated => status == AuthStatus.unauthenticated;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AuthState &&
        other.status == status &&
        other.usuario == usuario &&
        other.isLoading == isLoading &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(status, usuario, isLoading, errorMessage);
}
