import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/core/storage/token_storage.dart';
import 'package:incidencias_app/features/auth/application/auth_controller.dart';
import 'package:incidencias_app/features/auth/application/auth_state.dart';
import 'package:incidencias_app/features/auth/data/auth_repository.dart';
import 'package:incidencias_app/features/auth/domain/rol.dart';
import 'package:incidencias_app/features/auth/domain/usuario.dart';
import 'package:mocktail/mocktail.dart';

class MockTokenStorage extends Mock implements TokenStorage {}

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockTokenStorage mockTokenStorage;
  late MockAuthRepository mockAuthRepository;

  const sampleUsuario = Usuario(
    id: '11111111-1111-4111-8111-111111111111',
    nombre: 'Ana Usuario',
    email: 'usuario1@incidencias.dev',
    rol: Rol.usuario,
  );

  ProviderContainer createContainer({AuthState? seedState}) {
    final container = ProviderContainer(
      overrides: <Override>[
        tokenStorageProvider.overrideWithValue(mockTokenStorage),
        authRepositoryProvider.overrideWithValue(mockAuthRepository),
        if (seedState != null)
          authControllerProvider.overrideWith(
            () => AuthController(seedState),
          ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    mockTokenStorage = MockTokenStorage();
    mockAuthRepository = MockAuthRepository();
  });

  group('AuthController', () {
    test(
      'restaura la sesión como autenticado cuando existe un token válido',
      () async {
        when(() => mockTokenStorage.readToken())
            .thenAnswer((_) async => 'jwt-valido');
        when(() => mockAuthRepository.getMe())
            .thenAnswer((_) async => sampleUsuario);

        final container = createContainer();
        final states = <AuthState>[];
        final subscription = container.listen<AuthState>(
          authControllerProvider,
          (_, next) => states.add(next),
          fireImmediately: true,
        );
        addTearDown(subscription.close);

        expect(states.first, const AuthState.initializing());

        await container.read(authControllerProvider.notifier).restoreSession();

        final currentState = container.read(authControllerProvider);
        expect(currentState.isAuthenticated, isTrue);
        expect(currentState.usuario, sampleUsuario);
        verify(() => mockTokenStorage.readToken()).called(1);
        verify(() => mockAuthRepository.getMe()).called(1);
        verifyNever(() => mockTokenStorage.clearToken());
      },
    );

    test(
      'limpia el token almacenado y pasa a no autenticado si el token expiró',
      () async {
        when(() => mockTokenStorage.readToken())
            .thenAnswer((_) async => 'jwt-expirado');
        when(() => mockAuthRepository.getMe()).thenThrow(
          const ApiException(
            message: 'Token expirado',
            statusCode: 401,
            code: 'UNAUTHORIZED',
          ),
        );
        when(() => mockTokenStorage.clearToken()).thenAnswer((_) async {});

        final container = createContainer();

        await container.read(authControllerProvider.notifier).restoreSession();

        final currentState = container.read(authControllerProvider);
        expect(currentState.isUnauthenticated, isTrue);
        expect(currentState.usuario, isNull);
        verify(() => mockTokenStorage.clearToken()).called(1);
      },
    );

    test(
      'login transiciona por loading -> authenticated y persiste el token',
      () async {
        when(
          () => mockAuthRepository.login(
            email: 'usuario1@incidencias.dev',
            password: 'ClaveMockTest_1!',
          ),
        ).thenAnswer(
          (_) async => const LoginSession(
            token: 'nuevo-jwt-token',
            usuario: sampleUsuario,
          ),
        );
        when(() => mockTokenStorage.saveToken('nuevo-jwt-token'))
            .thenAnswer((_) async {});

        final container = createContainer(
          seedState: const AuthState.unauthenticated(),
        );
        final recorded = <AuthState>[];
        final subscription = container.listen<AuthState>(
          authControllerProvider,
          (_, next) => recorded.add(next),
        );
        addTearDown(subscription.close);

        final result =
            await container.read(authControllerProvider.notifier).login(
                  email: 'usuario1@incidencias.dev',
                  password: 'ClaveMockTest_1!',
                );

        expect(result, isTrue);
        expect(
          recorded,
          <AuthState>[
            const AuthState.unauthenticated(isLoading: true),
            const AuthState.authenticated(sampleUsuario),
          ],
        );
        verify(() => mockTokenStorage.saveToken('nuevo-jwt-token')).called(1);
      },
    );

    test(
      'login transiciona por loading -> unauthenticated con mensaje ante 401',
      () async {
        when(
          () => mockAuthRepository.login(
            email: 'usuario1@incidencias.dev',
            password: 'incorrecta',
          ),
        ).thenThrow(
          const ApiException(
            message: 'Credenciales inválidas',
            statusCode: 401,
            code: 'UNAUTHORIZED',
          ),
        );

        final container = createContainer(
          seedState: const AuthState.unauthenticated(),
        );
        final recorded = <AuthState>[];
        final subscription = container.listen<AuthState>(
          authControllerProvider,
          (_, next) => recorded.add(next),
        );
        addTearDown(subscription.close);

        final result =
            await container.read(authControllerProvider.notifier).login(
                  email: 'usuario1@incidencias.dev',
                  password: 'incorrecta',
                );

        expect(result, isFalse);
        expect(
          recorded,
          <AuthState>[
            const AuthState.unauthenticated(isLoading: true),
            const AuthState.unauthenticated(
              isLoading: false,
              errorMessage: 'Credenciales inválidas',
            ),
          ],
        );
        verifyNever(() => mockTokenStorage.saveToken(any()));
      },
    );

    test('logout elimina el token y limpia el usuario en sesión', () async {
      when(() => mockTokenStorage.clearToken()).thenAnswer((_) async {});

      final container = createContainer(
        seedState: const AuthState.authenticated(sampleUsuario),
      );

      await container.read(authControllerProvider.notifier).logout();

      final state = container.read(authControllerProvider);
      expect(state, const AuthState.unauthenticated());
      verify(() => mockTokenStorage.clearToken()).called(1);
    });
  });
}
