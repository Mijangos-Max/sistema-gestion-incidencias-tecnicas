import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/core/utils/date_formatter.dart';
import 'package:incidencias_app/core/widgets/incidencia_badges.dart';
import 'package:incidencias_app/core/widgets/responsive_body.dart';
import 'package:incidencias_app/core/widgets/state_views.dart';
import 'package:incidencias_app/features/auth/application/auth_controller.dart';
import 'package:incidencias_app/features/auth/domain/rol.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_providers.dart';
import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/incidencia.dart';
import 'package:incidencias_app/features/incidencias/presentation/widgets/asignar_tecnico_bottom_sheet.dart';
import 'package:incidencias_app/features/incidencias/presentation/widgets/diagnostico_bottom_sheet.dart';
import 'package:incidencias_app/features/incidencias/presentation/widgets/incidencia_timeline.dart';

class IncidenciaDetalleScreen extends ConsumerStatefulWidget {
  const IncidenciaDetalleScreen({
    required this.incidenciaId,
    super.key,
  });

  final String incidenciaId;

  @override
  ConsumerState<IncidenciaDetalleScreen> createState() =>
      _IncidenciaDetalleScreenState();
}

class _IncidenciaDetalleScreenState
    extends ConsumerState<IncidenciaDetalleScreen> {
  final _commentFormKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  bool _isUpdatingState = false;
  bool _isDeleting = false;
  bool _isSendingComment = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _refreshDetail() async {
    ref
      ..invalidate(incidenciaDetalleProvider(widget.incidenciaId))
      ..invalidate(incidenciaLogsProvider(widget.incidenciaId));
    await ref.read(incidenciaDetalleProvider(widget.incidenciaId).future);
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  Future<void> _handleCambiarEstado(EstadoIncidencia nuevoEstado) async {
    setState(() {
      _isUpdatingState = true;
    });

    try {
      await ref.read(incidenciaActionsProvider).cambiarEstado(
            incidenciaId: widget.incidenciaId,
            nuevoEstado: nuevoEstado,
          );
      _showSnackBar('Estado actualizado a "${nuevoEstado.label}".');
    } on ApiException catch (error) {
      _showSnackBar(error.message, isError: true);
    } on Object {
      _showSnackBar(
        'No se pudo actualizar el estado de la incidencia.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingState = false;
        });
      }
    }
  }

  Future<void> _openDiagnosticoSheet(Incidencia incidencia) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DiagnosticoBottomSheet(
        incidenciaId: incidencia.id,
        initialDiagnostico: incidencia.diagnostico,
      ),
    );

    if (saved == true) {
      _showSnackBar('Diagnóstico técnico registrado correctamente.');
    }
  }

  Future<void> _openAsignarTecnicoSheet(Incidencia incidencia) async {
    ref.invalidate(tecnicosDisponiblesProvider);
    final selectedName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AsignarTecnicoBottomSheet(
        incidenciaId: incidencia.id,
        tecnicoActualId: incidencia.tecnicoAsignado?.id,
      ),
    );

    if (selectedName != null && selectedName.isNotEmpty) {
      _showSnackBar('Incidencia asignada a $selectedName.');
    }
  }

  Future<void> _confirmAndDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final errorColor = Theme.of(dialogContext).colorScheme.error;
        return AlertDialog(
          title: const Text('Eliminar incidencia'),
          content: const Text(
            '¿Deseas eliminar esta incidencia? Dejará de mostrarse en los listados activos, conservando su bitácora de auditoría.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: errorColor),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      await ref
          .read(incidenciaActionsProvider)
          .eliminarIncidencia(widget.incidenciaId);
      if (!mounted) {
        return;
      }
      _showSnackBar('Incidencia eliminada correctamente.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/tablero');
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
      _showSnackBar(error.message, isError: true);
    } on Object {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
      _showSnackBar('No se pudo eliminar la incidencia.', isError: true);
    }
  }

  Future<void> _submitComment() async {
    final isValid = _commentFormKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    final text = _commentController.text.trim();
    FocusScope.of(context).unfocus();

    setState(() {
      _isSendingComment = true;
    });

    try {
      await ref.read(incidenciaActionsProvider).agregarComentario(
            incidenciaId: widget.incidenciaId,
            comentario: text,
          );
      if (!mounted) {
        return;
      }
      _commentController.clear();
      _showSnackBar('Comentario agregado.');
    } on ApiException catch (error) {
      _showSnackBar(error.message, isError: true);
    } on Object {
      _showSnackBar('No se pudo publicar el comentario.', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSendingComment = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final rol = authState.usuario?.rol ?? Rol.usuario;
    final detalleAsync = ref.watch(
      incidenciaDetalleProvider(widget.incidenciaId),
    );
    final logsAsync = ref.watch(incidenciaLogsProvider(widget.incidenciaId));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(rol.homeRoute);
            }
          },
        ),
        title: const Text('Detalle de incidencia'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Actualizar detalle',
            onPressed: () {
              ref
                ..invalidate(incidenciaDetalleProvider(widget.incidenciaId))
                ..invalidate(incidenciaLogsProvider(widget.incidenciaId));
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
          if (rol == Rol.supervisor && detalleAsync.hasValue)
            IconButton(
              tooltip: 'Eliminar incidencia',
              onPressed: _isDeleting ? null : _confirmAndDelete,
              icon: Icon(
                Icons.delete_outline_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: detalleAsync.when(
        loading: () => const LoadingView(
          message: 'Cargando detalle de la incidencia...',
        ),
        error: (error, _) => ErrorView(
          message: error.toString(),
          onRetry: () {
            ref
              ..invalidate(incidenciaDetalleProvider(widget.incidenciaId))
              ..invalidate(incidenciaLogsProvider(widget.incidenciaId));
          },
        ),
        data: (incidencia) {
          return Column(
            children: <Widget>[
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshDetail,
                  child: ResponsiveBody(
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      children: <Widget>[
                        _MainMetadataCard(incidencia: incidencia),
                        if (incidencia.tieneDiagnostico) ...<Widget>[
                          const SizedBox(height: 14),
                          _DiagnosticoCard(
                            diagnostico: incidencia.diagnostico!,
                          ),
                        ],
                        if (rol == Rol.tecnico || rol == Rol.supervisor) ...<
                            Widget>[
                          const SizedBox(height: 14),
                          _RoleActionsCard(
                            rol: rol,
                            incidencia: incidencia,
                            isUpdatingState: _isUpdatingState,
                            isDeleting: _isDeleting,
                            onCambiarEstado: _handleCambiarEstado,
                            onOpenDiagnostico: () =>
                                _openDiagnosticoSheet(incidencia),
                            onOpenAsignacion: () =>
                                _openAsignarTecnicoSheet(incidencia),
                            onDelete: _confirmAndDelete,
                          ),
                        ],
                        const SizedBox(height: 20),
                        Text(
                          'Historial y comentarios',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 12),
                        logsAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                          error: (error, _) => Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.error_outline_rounded,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'No se pudo cargar la bitácora: $error',
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => ref.invalidate(
                                      incidenciaLogsProvider(
                                        widget.incidenciaId,
                                      ),
                                    ),
                                    child: const Text('Reintentar'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          data: (logs) => IncidenciaTimeline(logs: logs),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _CommentComposerBar(
                formKey: _commentFormKey,
                controller: _commentController,
                isSending: _isSendingComment,
                onSubmit: _submitComment,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MainMetadataCard extends StatelessWidget {
  const _MainMetadataCard({required this.incidencia});

  final Incidencia incidencia;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tecnico = incidencia.tecnicoAsignado;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                EstadoChip(estado: incidencia.estado),
                PrioridadChip(prioridad: incidencia.prioridad),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              incidencia.titulo,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              incidencia.descripcion,
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.45,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 18),
            const Divider(height: 1),
            const SizedBox(height: 14),
            _MetadataRow(
              icon: Icons.person_outline_rounded,
              label: 'Reportado por',
              value:
                  '${incidencia.creadoPor.nombre} (${incidencia.creadoPor.email})',
            ),
            const SizedBox(height: 8),
            _MetadataRow(
              icon: tecnico != null
                  ? Icons.engineering_outlined
                  : Icons.person_off_outlined,
              label: 'Técnico asignado',
              value: tecnico != null
                  ? '${tecnico.nombre} (${tecnico.email})'
                  : 'Sin técnico asignado',
              highlightWarning: tecnico == null,
            ),
            const SizedBox(height: 8),
            _MetadataRow(
              icon: Icons.schedule_rounded,
              label: 'Fecha de creación',
              value: DateFormatter.formatDateTime(incidencia.createdAt),
            ),
            const SizedBox(height: 8),
            _MetadataRow(
              icon: Icons.update_rounded,
              label: 'Última actualización',
              value: DateFormatter.formatDateTime(incidencia.updatedAt),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.icon,
    required this.label,
    required this.value,
    this.highlightWarning = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlightWarning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          icon,
          size: 18,
          color: highlightWarning
              ? colorScheme.error
              : colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
              children: <InlineSpan>[
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text: value,
                  style: TextStyle(
                    color: highlightWarning
                        ? colorScheme.error
                        : colorScheme.onSurface,
                    fontWeight:
                        highlightWarning ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DiagnosticoCard extends StatelessWidget {
  const _DiagnosticoCard({required this.diagnostico});

  final String diagnostico;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      color: colorScheme.secondaryContainer.withOpacity(0.45),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.assignment_turned_in_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Diagnóstico técnico',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              diagnostico,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.42,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleActionsCard extends StatelessWidget {
  const _RoleActionsCard({
    required this.rol,
    required this.incidencia,
    required this.isUpdatingState,
    required this.isDeleting,
    required this.onCambiarEstado,
    required this.onOpenDiagnostico,
    required this.onOpenAsignacion,
    required this.onDelete,
  });

  final Rol rol;
  final Incidencia incidencia;
  final bool isUpdatingState;
  final bool isDeleting;
  final ValueChanged<EstadoIncidencia> onCambiarEstado;
  final VoidCallback onOpenDiagnostico;
  final VoidCallback onOpenAsignacion;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (rol == Rol.tecnico) {
      final nextState = incidencia.estado.nextAllowedTransition;
      final nextLabel = incidencia.estado.nextTransitionActionLabel;

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Gestión técnica',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  if (nextState != null && nextLabel != null)
                    FilledButton.icon(
                      onPressed: isUpdatingState
                          ? null
                          : () => onCambiarEstado(nextState),
                      icon: isUpdatingState
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              nextState == EstadoIncidencia.enProceso
                                  ? Icons.play_arrow_rounded
                                  : Icons.check_circle_outline_rounded,
                            ),
                      label: Text(nextLabel),
                    ),
                  OutlinedButton.icon(
                    onPressed: isUpdatingState ? null : onOpenDiagnostico,
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('Registrar diagnóstico'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final esTransferencia = incidencia.tecnicoAsignado != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Acciones de supervisión',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                if (!incidencia.estaResuelta)
                  FilledButton.icon(
                    onPressed: isDeleting ? null : onOpenAsignacion,
                    icon: Icon(
                      esTransferencia
                          ? Icons.swap_horiz_rounded
                          : Icons.person_add_alt_1_rounded,
                    ),
                    label: Text(
                      esTransferencia
                          ? 'Transferir técnico'
                          : 'Asignar técnico',
                    ),
                  ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error.withOpacity(0.6)),
                  ),
                  onPressed: isDeleting ? null : onDelete,
                  icon: isDeleting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_outline_rounded),
                  label: const Text('Eliminar incidencia'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentComposerBar extends StatelessWidget {
  const _CommentComposerBar({
    required this.formKey,
    required this.controller,
    required this.isSending,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      elevation: 4,
      color: colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: ResponsiveBody(
            child: Form(
              key: formKey,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: controller,
                      enabled: !isSending,
                      minLines: 1,
                      maxLines: 3,
                      maxLength: 1000,
                      textInputAction: TextInputAction.send,
                      onFieldSubmitted: (_) => onSubmit(),
                      decoration: const InputDecoration(
                        hintText: 'Escribe un comentario o seguimiento...',
                        counterText: '',
                        isDense: true,
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) {
                          return 'Escribe un comentario antes de enviar';
                        }
                        if (trimmed.length > 1000) {
                          return 'Máximo 1000 caracteres';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    tooltip: 'Enviar comentario',
                    onPressed: isSending ? null : onSubmit,
                    icon: isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
