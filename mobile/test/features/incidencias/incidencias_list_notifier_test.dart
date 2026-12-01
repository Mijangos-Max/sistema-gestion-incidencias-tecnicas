import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_filter.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_list_notifier.dart';
import 'package:incidencias_app/features/incidencias/data/incidencias_repository.dart';
import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/paginated_result.dart';
import 'package:incidencias_app/features/incidencias/domain/prioridad.dart';
import 'package:incidencias_app/features/incidencias/domain/usuario_resumen.dart';
import 'package:mocktail/mocktail.dart';

class MockIncidenciasRepository extends Mock implements IncidenciasRepository {}

void main() {
  late MockIncidenciasRepository mockRepository;

  final sampleIncidencia = Incidencia(
    id: '22222222-2222-4222-8222-222222222222',
    titulo: 'No enciende el monitor',
    descripcion: 'El monitor del puesto 12 no enciende desde esta mañana',
    prioridad: Prioridad.alta,
    estado: EstadoIncidencia.abierta,
    creadoPor: const UsuarioResumen(
      id: '11111111-1111-4111-8111-111111111111',
      nombre: 'Ana Usuario',
      email: 'usuario1@incidencias.dev',
    ),
    createdAt: DateTime.utc(2026, 12, 1, 10),
    updatedAt: DateTime.utc(2026, 12, 1, 10),
  );

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: <Override>[
        incidenciasRepositoryProvider.overrideWithValue(mockRepository),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    mockRepository = MockIncidenciasRepository();
  });

  group('IncidenciasListNotifier', () {
    test(
      'transiciona de AsyncLoading a AsyncData con lista no vacía',
      () async {
        when(
          () => mockRepository.listarIncidencias(
            estado: any(named: 'estado'),
            prioridad: any(named: 'prioridad'),
            tecnicoId: any(named: 'tecnicoId'),
            sinAsignar: any(named: 'sinAsignar'),
            page: 1,
            limit: IncidenciasListNotifier.defaultPageSize,
          ),
        ).thenAnswer(
          (_) async => PaginatedResult<Incidencia>(
            items: <Incidencia>[sampleIncidencia],
            meta: const PaginationMeta(
              page: 1,
              limit: 20,
              total: 1,
              totalPages: 1,
            ),
          ),
        );

        final container = createContainer();
        final transitions = <AsyncValue<IncidenciasListState>>[];
        final sub = container.listen<AsyncValue<IncidenciasListState>>(
          incidenciasListProvider,
          (_, next) => transitions.add(next),
          fireImmediately: true,
        );
        addTearDown(sub.close);

        expect(
          transitions.first,
          isA<AsyncLoading<IncidenciasListState>>(),
        );

        final resolved = await container.read(incidenciasListProvider.future);
        expect(resolved.items, <Incidencia>[sampleIncidencia]);
        expect(resolved.isEmpty, isFalse);
        expect(
          transitions.last,
          isA<AsyncData<IncidenciasListState>>(),
        );
      },
    );

    test(
      'transiciona de AsyncLoading a AsyncData cuando la lista está vacía',
      () async {
        when(
          () => mockRepository.listarIncidencias(
            estado: any(named: 'estado'),
            prioridad: any(named: 'prioridad'),
            tecnicoId: any(named: 'tecnicoId'),
            sinAsignar: any(named: 'sinAsignar'),
            page: 1,
            limit: IncidenciasListNotifier.defaultPageSize,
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

        final container = createContainer();
        expect(
          container.read(incidenciasListProvider),
          isA<AsyncLoading<IncidenciasListState>>(),
        );

        final resolved = await container.read(incidenciasListProvider.future);
        expect(resolved.items, isEmpty);
        expect(resolved.isEmpty, isTrue);
        expect(
          container.read(incidenciasListProvider),
          isA<AsyncData<IncidenciasListState>>(),
        );
      },
    );

    test(
      'transiciona de AsyncLoading a AsyncError cuando el repositorio lanza ApiException',
      () async {
        const apiError = ApiException(
          message: 'Error interno del servidor.',
          statusCode: 500,
          code: 'INTERNAL_ERROR',
        );

        when(
          () => mockRepository.listarIncidencias(
            estado: any(named: 'estado'),
            prioridad: any(named: 'prioridad'),
            tecnicoId: any(named: 'tecnicoId'),
            sinAsignar: any(named: 'sinAsignar'),
            page: 1,
            limit: IncidenciasListNotifier.defaultPageSize,
          ),
        ).thenAnswer((_) async => throw apiError);

        final container = createContainer();
        final transitions = <AsyncValue<IncidenciasListState>>[];
        final sub = container.listen<AsyncValue<IncidenciasListState>>(
          incidenciasListProvider,
          (_, next) => transitions.add(next),
          fireImmediately: true,
        );
        addTearDown(sub.close);

        expect(
          transitions.first,
          isA<AsyncLoading<IncidenciasListState>>(),
        );

        await expectLater(
          container.read(incidenciasListProvider.future),
          throwsA(isA<ApiException>()),
        );

        final current = container.read(incidenciasListProvider);
        expect(current, isA<AsyncError<IncidenciasListState>>());
        expect(current.error, same(apiError));
      },
    );

    test(
      'cambiar el filtro dispara una recarga con los parámetros actualizados',
      () async {
        when(
          () => mockRepository.listarIncidencias(
            estado: null,
            prioridad: null,
            sinAsignar: false,
            page: 1,
            limit: IncidenciasListNotifier.defaultPageSize,
          ),
        ).thenAnswer(
          (_) async => PaginatedResult<Incidencia>(
            items: <Incidencia>[sampleIncidencia],
            meta: const PaginationMeta(
              page: 1,
              limit: 20,
              total: 1,
              totalPages: 1,
            ),
          ),
        );

        when(
          () => mockRepository.listarIncidencias(
            estado: EstadoIncidencia.resuelta,
            prioridad: null,
            sinAsignar: false,
            page: 1,
            limit: IncidenciasListNotifier.defaultPageSize,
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

        final container = createContainer();
        final sub = container.listen<AsyncValue<IncidenciasListState>>(
          incidenciasListProvider,
          (_, __) {},
          fireImmediately: true,
        );
        addTearDown(sub.close);

        final initial = await container.read(incidenciasListProvider.future);
        expect(initial.items, hasLength(1));

        container
            .read(incidenciasFilterProvider.notifier)
            .setEstado(EstadoIncidencia.resuelta);

        final filtered = await container.read(incidenciasListProvider.future);
        expect(filtered.items, isEmpty);

        verify(
          () => mockRepository.listarIncidencias(
            estado: null,
            prioridad: null,
            sinAsignar: false,
            page: 1,
            limit: IncidenciasListNotifier.defaultPageSize,
          ),
        ).called(1);
        verify(
          () => mockRepository.listarIncidencias(
            estado: EstadoIncidencia.resuelta,
            prioridad: null,
            sinAsignar: false,
            page: 1,
            limit: IncidenciasListNotifier.defaultPageSize,
          ),
        ).called(1);
      },
    );
  });
}
