import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/core/widgets/state_views.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_providers.dart';
import 'package:incidencias_app/features/incidencias/domain/tecnico_carga.dart';

class AsignarTecnicoBottomSheet extends ConsumerStatefulWidget {
  const AsignarTecnicoBottomSheet({
    required this.incidenciaId,
    super.key,
    this.tecnicoActualId,
  });

  final String incidenciaId;
  final String? tecnicoActualId;

  @override
  ConsumerState<AsignarTecnicoBottomSheet> createState() =>
      _AsignarTecnicoBottomSheetState();
}

class _AsignarTecnicoBottomSheetState
    extends ConsumerState<AsignarTecnicoBottomSheet> {
  String? _submittingTecnicoId;
  String? _inlineError;

  Future<void> _selectTecnico(TecnicoCarga tecnico) async {
    setState(() {
      _submittingTecnicoId = tecnico.id;
      _inlineError = null;
    });

    try {
      await ref.read(incidenciaActionsProvider).asignarTecnico(
            incidenciaId: widget.incidenciaId,
            tecnicoId: tecnico.id,
          );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(tecnico.nombre);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _submittingTecnicoId = null;
        _inlineError = error.message;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _submittingTecnicoId = null;
        _inlineError = 'No se pudo asignar el técnico seleccionado.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tecnicosAsync = ref.watch(tecnicosDisponiblesProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final esTransferencia = widget.tecnicoActualId != null;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                esTransferencia ? 'Transferir incidencia' : 'Asignar técnico',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Selecciona un técnico disponible según su carga de trabajo activa.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (_inlineError != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  _inlineError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Flexible(
                child: tecnicosAsync.when(
                  loading: () => const LoadingView(
                    message: 'Consultando carga de técnicos...',
                  ),
                  error: (error, _) => ErrorView(
                    message: error.toString(),
                    onRetry: () => ref.invalidate(tecnicosDisponiblesProvider),
                  ),
                  data: (tecnicos) {
                    if (tecnicos.isEmpty) {
                      return const EmptyView(
                        icon: Icons.engineering_outlined,
                        title: 'Sin técnicos disponibles',
                        subtitle:
                            'No se encontraron técnicos activos registrados en el sistema.',
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: tecnicos.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final tecnico = tecnicos[index];
                        final isCurrent =
                            tecnico.id == widget.tecnicoActualId;
                        final isSubmitting =
                            _submittingTecnicoId == tecnico.id;
                        final isBusy = _submittingTecnicoId != null;

                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            enabled: !isCurrent && !isBusy,
                            onTap: isCurrent || isBusy
                                ? null
                                : () => _selectTecnico(tecnico),
                            leading: CircleAvatar(
                              backgroundColor: isCurrent
                                  ? colorScheme.secondaryContainer
                                  : colorScheme.primaryContainer,
                              child: Icon(
                                Icons.engineering_outlined,
                                color: isCurrent
                                    ? colorScheme.onSecondaryContainer
                                    : colorScheme.onPrimaryContainer,
                              ),
                            ),
                            title: Text(
                              tecnico.nombre,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              isCurrent
                                  ? '${tecnico.email} · Asignado actualmente'
                                  : tecnico.email,
                            ),
                            trailing: isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                    ),
                                  )
                                : Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.secondaryContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '${tecnico.incidenciasActivas} activas',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color:
                                            colorScheme.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
