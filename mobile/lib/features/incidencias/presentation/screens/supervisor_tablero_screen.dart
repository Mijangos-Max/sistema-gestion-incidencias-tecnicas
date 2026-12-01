import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:incidencias_app/core/widgets/responsive_body.dart';
import 'package:incidencias_app/core/widgets/state_views.dart';
import 'package:incidencias_app/features/auth/application/auth_controller.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_filter.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_list_notifier.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_providers.dart';
import 'package:incidencias_app/features/incidencias/domain/estadisticas_tablero.dart';
import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';
import 'package:incidencias_app/features/incidencias/presentation/widgets/incidencia_card.dart';
import 'package:incidencias_app/features/incidencias/presentation/widgets/user_header_actions.dart';

class SupervisorTableroScreen extends ConsumerStatefulWidget {
  const SupervisorTableroScreen({super.key});

  @override
  ConsumerState<SupervisorTableroScreen> createState() =>
      _SupervisorTableroScreenState();
}

class _SupervisorTableroScreenState
    extends ConsumerState<SupervisorTableroScreen> {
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

  Future<void> _refreshAll() async {
    ref.invalidate(estadisticasTableroProvider);
    await ref.read(incidenciasListProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(authControllerProvider).usuario;
    final statsAsync = ref.watch(estadisticasTableroProvider);
    final filter = ref.watch(incidenciasFilterProvider);
    final listAsync = ref.watch(incidenciasListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tablero global'),
        actions: <Widget>[
          if (usuario != null) UserHeaderActions(usuario: usuario),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ResponsiveBody(
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: _StatsOverviewSection(
                    statsAsync: statsAsync,
                    activeFilter: filter,
                    onSelectFilter: (estado, {bool sinAsignar = false}) {
                      final notifier =
                          ref.read(incidenciasFilterProvider.notifier);
                      if (sinAsignar) {
                        notifier.setSinAsignar(true);
                      } else if (estado != null) {
                        notifier.setEstado(estado);
                      } else {
                        notifier.clearAll();
                      }
                    },
                    onRetry: () => ref.invalidate(estadisticasTableroProvider),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: <Widget>[
                      FilterChip(
                        label: const Text('Todos'),
                        selected: !filter.sinAsignar && filter.estado == null,
                        onSelected: (_) {
                          ref
                              .read(incidenciasFilterProvider.notifier)
                              .clearAll();
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        avatar: const Icon(Icons.person_off_outlined, size: 16),
                        label: const Text('Sin asignar'),
                        selected: filter.sinAsignar,
                        onSelected: (selected) {
                          ref
                              .read(incidenciasFilterProvider.notifier)
                              .setSinAsignar(selected);
                        },
                      ),
                      const SizedBox(width: 8),
                      for (final estado in EstadoIncidencia.values) ...<Widget>[
                        FilterChip(
                          label: Text(estado.label),
                          selected:
                              !filter.sinAsignar && filter.estado == estado,
                          onSelected: (selected) {
                            ref
                                .read(incidenciasFilterProvider.notifier)
                                .setEstado(selected ? estado : null);
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ),
              ...listAsync.when<List<Widget>>(
                loading: () => const <Widget>[
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: LoadingView(
                      message: 'Cargando incidencias del tablero...',
                    ),
                  ),
                ],
                error: (error, _) => <Widget>[
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ErrorView(
                      message: error.toString(),
                      onRetry: _refreshAll,
                    ),
                  ),
                ],
                data: (listState) {
                  if (listState.isEmpty) {
                    return <Widget>[
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyView(
                          icon: filter.hasActiveFilter
                              ? Icons.filter_list_off_rounded
                              : Icons.inbox_outlined,
                          title: filter.hasActiveFilter
                              ? 'Sin coincidencias'
                              : 'No hay incidencias registradas',
                          subtitle: filter.hasActiveFilter
                              ? 'No existen incidencias que cumplan con el filtro activo.'
                              : 'Las nuevas incidencias reportadas por los usuarios aparecerán aquí.',
                          action: filter.hasActiveFilter
                              ? OutlinedButton.icon(
                                  onPressed: () {
                                    ref
                                        .read(
                                          incidenciasFilterProvider.notifier,
                                        )
                                        .clearAll();
                                  },
                                  icon: const Icon(Icons.clear_all_rounded),
                                  label: const Text('Ver todas'),
                                )
                              : null,
                        ),
                      ),
                    ];
                  }

                  return <Widget>[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      sliver: SliverList.separated(
                        itemCount: listState.items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final incidencia = listState.items[index];
                          return IncidenciaCard(
                            incidencia: incidencia,
                            onTap: () =>
                                context.push('/incidencias/${incidencia.id}'),
                          );
                        },
                      ),
                    ),
                    if (listState.isLoadingMore || listState.hasMore)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: listState.isLoadingMore
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.4,
                                      ),
                                    ),
                                  ),
                                )
                              : Center(
                                  child: TextButton.icon(
                                    onPressed: () {
                                      ref
                                          .read(
                                            incidenciasListProvider.notifier,
                                          )
                                          .loadMore();
                                    },
                                    icon:
                                        const Icon(Icons.expand_more_rounded),
                                    label:
                                        const Text('Cargar más incidencias'),
                                  ),
                                ),
                        ),
                      ),
                  ];
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsOverviewSection extends StatelessWidget {
  const _StatsOverviewSection({
    required this.statsAsync,
    required this.activeFilter,
    required this.onSelectFilter,
    required this.onRetry,
  });

  final AsyncValue<EstadisticasTablero> statsAsync;
  final IncidenciasFilter activeFilter;
  final void Function(EstadoIncidencia? estado, {bool sinAsignar})
      onSelectFilter;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return statsAsync.when(
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
          ),
        ),
      ),
      error: (error, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Icon(Icons.warning_amber_rounded, color: colorScheme.error),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No se pudieron cargar los indicadores: $error',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              TextButton(
                onPressed: onRetry,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      data: (stats) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 600 ? 5 : 2;
            const spacing = 10.0;
            final cardWidth =
                (constraints.maxWidth - (spacing * (columns - 1))) / columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: <Widget>[
                _KpiCard(
                  width: cardWidth,
                  label: 'Total',
                  value: stats.total,
                  icon: Icons.assessment_outlined,
                  accent: colorScheme.primary,
                  selected:
                      !activeFilter.sinAsignar && activeFilter.estado == null,
                  onTap: () => onSelectFilter(null),
                ),
                _KpiCard(
                  width: cardWidth,
                  label: 'Sin asignar',
                  value: stats.sinAsignar,
                  icon: Icons.person_off_outlined,
                  accent: stats.sinAsignar > 0
                      ? colorScheme.error
                      : colorScheme.outline,
                  selected: activeFilter.sinAsignar,
                  onTap: () => onSelectFilter(null, sinAsignar: true),
                ),
                _KpiCard(
                  width: cardWidth,
                  label: 'Abiertas',
                  value: stats.abiertas,
                  icon: Icons.inbox_rounded,
                  accent: const Color(0xFF2563EB),
                  selected: !activeFilter.sinAsignar &&
                      activeFilter.estado == EstadoIncidencia.abierta,
                  onTap: () => onSelectFilter(EstadoIncidencia.abierta),
                ),
                _KpiCard(
                  width: cardWidth,
                  label: 'En proceso',
                  value: stats.enProceso,
                  icon: Icons.handyman_outlined,
                  accent: const Color(0xFFD97706),
                  selected: !activeFilter.sinAsignar &&
                      activeFilter.estado == EstadoIncidencia.enProceso,
                  onTap: () => onSelectFilter(EstadoIncidencia.enProceso),
                ),
                _KpiCard(
                  width: columns == 2 ? constraints.maxWidth : cardWidth,
                  label: 'Resueltas',
                  value: stats.resueltas,
                  icon: Icons.check_circle_outline_rounded,
                  accent: const Color(0xFF16A34A),
                  selected: !activeFilter.sinAsignar &&
                      activeFilter.estado == EstadoIncidencia.resuelta,
                  onTap: () => onSelectFilter(EstadoIncidencia.resuelta),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final double width;
  final String label;
  final int value;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected
                ? accent
                : colorScheme.outlineVariant.withOpacity(0.65),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 20, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        value.toString(),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
