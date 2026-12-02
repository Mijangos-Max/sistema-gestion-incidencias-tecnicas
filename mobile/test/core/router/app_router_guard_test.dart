import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incidencias_app/app.dart';
import 'package:incidencias_app/core/router/app_router.dart';
import 'package:incidencias_app/core/storage/token_storage.dart';
import 'package:incidencias_app/features/auth/application/auth_controller.dart';
import 'package:incidencias_app/features/auth/application/auth_state.dart';
import 'package:incidencias_app/features/auth/data/auth_repository.dart';
import 'package:incidencias_app/features/auth/domain/rol.dart';
import 'package:incidencias_app/features/auth/domain/usuario.dart';
import 'package:incidencias_app/features/auth/presentation/login_screen.dart';
import 'package:incidencias_app/features/incidencias/data/incidencias_repository.dart';
import 'package:incidencias_app/features/incidencias/domain/estadisticas_tablero.dart';
import 'package:incidencias_app/features/incidencias/domain/incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/paginated_result.dart';
import 'package:incidencias_app/features/incidencias/domain/prioridad.dart';
import 'package:mocktail/mocktail.dart';

class MockTokenStorage extends Mock implements TokenStorage {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockIncidenciasRepository extends Mock implements IncidenciasRepository {}

void main() {
  late MockTokenStorage mockTokenStorage;
  late MockAuthRepository mockAuthRepository;
  late MockIncidenciasRepository mockIncidenciasRepository;

  const usuarioNormal = Usuario(
    id: '11111111-1111-4111-8111-111111111111',
    nombre: 'Ana Usuario',
    email: 'usuario1@incidencias.dev',
    rol: Rol.usuario,
  );

  const supervisorUser = Usuario(
    id: '33333333-3333-4333-8333-333333333333',
    nombre: 'Sofía Supervisora',
    email: 'supervisor@incidencias.dev',
    rol: Rol.supervisor,
  );

  setUpAll(() {
    registerFallbackValue(Prioridad.media);
  });

  setUp(() {
    mockTokenStorage = MockTokenStorage();
    mockAuthRepository = MockAuthRepository();
    mockIncidenciasRepository = MockIncidenciasRepository();

    when(
      () => mockIncidenciasRepository.listarIncidencias(
        estado: any(named: 'estado'),
        prioridad: any(named: 'prioridad'),
        tecnicoId: any(named: 'tecnicoId'),
        sinAsignar: any(named: 'sinAsignar'),
        page: any(named: 'page'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer(
      (_) async => const PaginatedResult<Incidencia>(
        items: <Incidencia>[],
        meta: PaginationMeta(
          page: 1,
          limit: 20,
          total: 0,
          totalPages: 1,
        ),
      ),
    );

    when(() => mockIncidenciasRepository.obtenerEstadisticas()).thenAnswer(
      (_) async => const EstadisticasTablero(
        total: 8,
        sinAsignar: 2,
        abiertas: 3,
        enProceso: 3,
        resueltas: 2,
      ),
    );
  });

  Widget buildTestApp({
    required AuthState authState,
    String initialLocation = '/splash',
  }) {
    return ProviderScope(
      overrides: <Override>[
        tokenStorageProvider.overrideWithValue(mockTokenStorage),
        authRepositoryProvider.overrideWithValue(mockAuthRepository),
        incidenciasRepositoryProvider
            .overrideWithValue(mockIncidenciasRepository),
        initialLocationProvider.overrideWithValue(initialLocation),
        authControllerProvider.overrideWith(() => AuthController(authState)),
      ],
      child: const IncidenciasApp(),
    );
  }

  group('GoRouter guards y validaciones de formularios', () {
    testWidgets(
      'usuario no autenticado es redirigido automáticamente a LoginScreen',
      (tester) async {
        await tester.pumpWidget(
          buildTestApp(
            authState: const AuthState.unauthenticated(),
            initialLocation: '/incidencias',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Iniciar sesión'), findsOneWidget);
      },
    );

    testWidgets(
      'LoginScreen rechaza campos vacíos y correo inválido sin llamar a AuthRepository.login',
      (tester) async {
        await tester.pumpWidget(
          buildTestApp(
            authState: const AuthState.unauthenticated(),
            initialLocation: '/login',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Ingresa tu correo electrónico'), findsOneWidget);
        expect(find.text('Ingresa tu contraseña'), findsOneWidget);
        verifyNever(
          () => mockAuthRepository.login(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        );

        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'correo-invalido',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'ClaveMockTest_1!',
        );
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('Ingresa un correo electrónico válido'),
          findsOneWidget,
        );
        verifyNever(
          () => mockAuthRepository.login(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        );
      },
    );

    testWidgets(
      'USUARIO autenticado intentando acceder a /tablero es redirigido a /incidencias ("Mis incidencias")',
      (tester) async {
        await tester.pumpWidget(
          buildTestApp(
            authState: const AuthState.authenticated(usuarioNormal),
            initialLocation: '/tablero',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mis incidencias'), findsOneWidget);
        expect(find.text('Tablero global'), findsNothing);
      },
    );

    testWidgets(
      'SUPERVISOR autenticado es dirigido a /tablero ("Tablero global") y mantiene instancia única de GoRouter',
      (tester) async {
        final container = ProviderContainer(
          overrides: <Override>[
            tokenStorageProvider.overrideWithValue(mockTokenStorage),
            authRepositoryProvider.overrideWithValue(mockAuthRepository),
            incidenciasRepositoryProvider
                .overrideWithValue(mockIncidenciasRepository),
            authControllerProvider.overrideWith(
              () => AuthController(const AuthState.unauthenticated()),
            ),
          ],
        );
        addTearDown(container.dispose);

        final routerBefore = container.read(appRouterProvider);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const IncidenciasApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);

        when(
          () => mockAuthRepository.login(
            email: 'supervisor@incidencias.dev',
            password: 'ClaveMockTest_1!',
          ),
        ).thenAnswer(
          (_) async => const LoginSession(
            token: 'supervisor-jwt',
            usuario: supervisorUser,
          ),
        );
        when(() => mockTokenStorage.saveToken('supervisor-jwt'))
            .thenAnswer((_) async {});

        await container.read(authControllerProvider.notifier).login(
              email: 'supervisor@incidencias.dev',
              password: 'ClaveMockTest_1!',
            );
        await tester.pumpAndSettle();

        final routerAfter = container.read(appRouterProvider);
        expect(identical(routerBefore, routerAfter), isTrue);
        expect(find.text('Tablero global'), findsOneWidget);
      },
    );

    testWidgets(
      'CrearIncidenciaScreen valida título corto (<5) y descripción corta (<10) sin llamar al repositorio',
      (tester) async {
        await tester.pumpWidget(
          buildTestApp(
            authState: const AuthState.authenticated(usuarioNormal),
            initialLocation: '/incidencias/nueva',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nueva incidencia'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('crear_titulo_field')),
          'PC',
        );
        await tester.enterText(
          find.byKey(const Key('crear_descripcion_field')),
          'Falla',
        );

        await tester.ensureVisible(find.byKey(const Key('crear_submit_button')));
        await tester.tap(find.byKey(const Key('crear_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('El título debe tener al menos 5 caracteres'),
          findsOneWidget,
        );
        expect(
          find.text('La descripción debe tener al menos 10 caracteres'),
          findsOneWidget,
        );

        verifyNever(
          () => mockIncidenciasRepository.crearIncidencia(
            titulo: any(named: 'titulo'),
            descripcion: any(named: 'descripcion'),
            prioridad: any(named: 'prioridad'),
          ),
        );
      },
    );
  });
}
