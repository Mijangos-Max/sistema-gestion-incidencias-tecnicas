import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:incidencias_app/core/widgets/responsive_body.dart';
import 'package:incidencias_app/core/widgets/state_views.dart';
import 'package:incidencias_app/features/auth/application/auth_controller.dart';
import 'package:incidencias_app/features/auth/domain/rol.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_filter.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_list_notifier.dart';
import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';
import 'package:incidencias_app/features/incidencias/presentation/widgets/incidencia_card.dart';
import 'package:incidencias_app/features/incidencias/presentation/widgets/user_header_actions.dart';

class IncidenciasScreen extends ConsumerStatefulWidget {
  const IncidenciasScreen({super.key});

  @override
  ConsumerState<IncidenciasScreen> createState() => _IncidenciasScreenState();
}

class _IncidenciasScreenState extends ConsumerState<IncidenciasScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      ref.read(incidenciasListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final usuario = authState.usuario;
    final rol = usuario?.rol ?? Rol.usuario;
    final esUsuario = rol == Rol.usuario;
    final filter = ref.watch(incidenciasFilterProvider);
    final listAsync = ref.watch(incidenciasListProvider);

    final screenTitle =
        esUsuario ? 'Mis incidencias' : 'Incidencias asignadas';

    return Scaffold(
      appBar: AppBar(
        title: Text(screenTitle),
        actions: <Widget>[
          if (usuario != null) UserHeaderActions(usuario: usuario),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: esUsuario
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/incidencias/nueva'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva incidencia'),
            )
          : null,
      body: Column(
        children: <Widget>[
          ResponsiveBody(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: <Widget>[
                  FilterChip(
                    label: const Text('Todas'),
                    selected: filter.estado == null,
                    onSelected: (_) {
                      ref
                          .read(incidenciasFilterProvider.notifier)
                          .setEstado(null);
                    },
                  ),
                  const SizedBox(width: 8),
                  for (final estado in EstadoIncidencia.values) ...<Widget>[
                    FilterChip(
                      label: Text(estado.label),
                      selected: filter.estado == estado,
                      onSelected: (selected) {
                        ref.read(incidenciasFilterProvider.notifier).setEstado(
                              selected ? estado : null,
                            );
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: listAsync.when(
              loading: () => const LoadingView(
                message: 'Consultando incidencias...',
              ),
              error: (error, _) => ErrorView(
                message: error.toString(),
                onRetry: () {
                  ref.read(incidenciasListProvider.notifier).refresh();
                },
              ),
              data: (listState) {
                if (listState.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () =>
                        ref.read(incidenciasListProvider.notifier).refresh(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: <Widget>[
                        const SizedBox(height: 64),
                        if (filter.hasActiveFilter)
                          EmptyView(
                            icon: Icons.filter_list_off_rounded,
                            title: 'Sin incidencias en este estado',
                            subtitle:
                                'No se encontraron incidencias con el filtro seleccionado.',
                            action: OutlinedButton.icon(
                              onPressed: () {
                                ref
                                    .read(incidenciasFilterProvider.notifier)
                                    .clearAll();
                              },
                              icon: const Icon(Icons.clear_all_rounded),
                              label: const Text('Mostrar todas'),
                            ),
                          )
                        else if (esUsuario)
                          EmptyView(
                            icon: Icons.assignment_outlined,
                            title: 'Aún no tienes incidencias',
                            subtitle:
                                'Cuando reportes un problema técnico aparecerá aquí con su seguimiento en tiempo real.',
                            action: FilledButton.icon(
                              onPressed: () =>
                                  context.push('/incidencias/nueva'),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Nueva incidencia'),
                            ),
                          )
                        else
                          const EmptyView(
                            icon: Icons.task_alt_rounded,
                            title: 'Sin incidencias asignadas',
                            subtitle:
                                'Por ahora no tienes incidencias técnicas asignadas pendientes de atención.',
                          ),
                      ],
                    ),
                  );
                }

                final extraFooter =
                    listState.isLoadingMore || listState.hasMore ? 1 : 0;

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(incidenciasListProvider.notifier).refresh(),
                  child: ResponsiveBody(
                    child: ListView.separated(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        esUsuario ? 96 : 24,
                      ),
                      itemCount: listState.items.length + extraFooter,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (index >= listState.items.length) {
                          return _PaginationFooter(
                            isLoadingMore: listState.isLoadingMore,
                            errorMessage: listState.loadMoreError,
                            onLoadMore: () {
                              ref
                                  .read(incidenciasListProvider.notifier)
                                  .loadMore();
                            },
                          );
                        }

                        final incidencia = listState.items[index];
                        return IncidenciaCard(
                          incidencia: incidencia,
                          showCreator: !esUsuario,
                          onTap: () =>
                              context.push('/incidencias/${incidencia.id}'),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.isLoadingMore,
    required this.onLoadMore,
    this.errorMessage,
  });

  final bool isLoadingMore;
  final String? errorMessage;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: <Widget>[
          if (errorMessage != null) ...<Widget>[
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
            ),
            const SizedBox(height: 6),
          ],
          TextButton.icon(
            onPressed: onLoadMore,
            icon: const Icon(Icons.expand_more_rounded),
            label: const Text('Cargar más incidencias'),
          ),
        ],
      ),
    );
  }
}
