import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_filter.dart';
import 'package:incidencias_app/features/incidencias/data/incidencias_repository.dart';
import 'package:incidencias_app/features/incidencias/domain/incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/paginated_result.dart';

class IncidenciasListState {
  const IncidenciasListState({
    required this.items,
    required this.meta,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<Incidencia> items;
  final PaginationMeta meta;
  final bool isLoadingMore;
  final String? loadMoreError;

  bool get isEmpty => items.isEmpty;
  bool get hasMore => meta.hasNextPage;

  IncidenciasListState copyWith({
    List<Incidencia>? items,
    PaginationMeta? meta,
    bool? isLoadingMore,
    String? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return IncidenciasListState(
      items: items ?? this.items,
      meta: meta ?? this.meta,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
    );
  }
}

class IncidenciasListNotifier extends AsyncNotifier<IncidenciasListState> {
  static const int defaultPageSize = 20;

  @override
  Future<IncidenciasListState> build() async {
    final filter = ref.watch(incidenciasFilterProvider);
    final repository = ref.watch(incidenciasRepositoryProvider);

    final result = await repository.listarIncidencias(
      estado: filter.estado,
      prioridad: filter.prioridad,
      sinAsignar: filter.sinAsignar,
      page: 1,
      limit: defaultPageSize,
    );

    return IncidenciasListState(
      items: result.items,
      meta: result.meta,
    );
  }

  Future<void> refresh() async {
    final filter = ref.read(incidenciasFilterProvider);
    final repository = ref.read(incidenciasRepositoryProvider);

    state = const AsyncLoading<IncidenciasListState>();
    state = await AsyncValue.guard<IncidenciasListState>(() async {
      final result = await repository.listarIncidencias(
        estado: filter.estado,
        prioridad: filter.prioridad,
        sinAsignar: filter.sinAsignar,
        page: 1,
        limit: defaultPageSize,
      );
      return IncidenciasListState(
        items: result.items,
        meta: result.meta,
      );
    });
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null ||
        current.isLoadingMore ||
        !current.hasMore ||
        state.isLoading) {
      return;
    }

    final filter = ref.read(incidenciasFilterProvider);
    final repository = ref.read(incidenciasRepositoryProvider);

    state = AsyncData<IncidenciasListState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    try {
      final nextPage = current.meta.page + 1;
      final result = await repository.listarIncidencias(
        estado: filter.estado,
        prioridad: filter.prioridad,
        sinAsignar: filter.sinAsignar,
        page: nextPage,
        limit: current.meta.limit,
      );

      final existingIds = current.items.map((item) => item.id).toSet();
      final merged = <Incidencia>[
        ...current.items,
        ...result.items.where((item) => !existingIds.contains(item.id)),
      ];

      state = AsyncData<IncidenciasListState>(
        IncidenciasListState(
          items: merged,
          meta: result.meta,
        ),
      );
    } on ApiException catch (error) {
      state = AsyncData<IncidenciasListState>(
        current.copyWith(
          isLoadingMore: false,
          loadMoreError: error.message,
        ),
      );
    } on Object {
      state = AsyncData<IncidenciasListState>(
        current.copyWith(
          isLoadingMore: false,
          loadMoreError: 'No se pudieron cargar más incidencias.',
        ),
      );
    }
  }
}

final incidenciasListProvider =
    AsyncNotifierProvider<IncidenciasListNotifier, IncidenciasListState>(
  IncidenciasListNotifier.new,
);
