import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_providers.dart';

class DiagnosticoBottomSheet extends ConsumerStatefulWidget {
  const DiagnosticoBottomSheet({
    required this.incidenciaId,
    super.key,
    this.initialDiagnostico,
  });

  final String incidenciaId;
  final String? initialDiagnostico;

  @override
  ConsumerState<DiagnosticoBottomSheet> createState() =>
      _DiagnosticoBottomSheetState();
}

class _DiagnosticoBottomSheetState
    extends ConsumerState<DiagnosticoBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _isSaving = false;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialDiagnostico ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    setState(() {
      _isSaving = true;
      _inlineError = null;
    });

    try {
      await ref.read(incidenciaActionsProvider).registrarDiagnostico(
            incidenciaId: widget.incidenciaId,
            diagnostico: _controller.text.trim(),
          );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
        _inlineError = error.message;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
        _inlineError = 'No se pudo guardar el diagnóstico. Intenta de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewInsets = MediaQuery.of(context).viewInsets;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 4, 24, 24 + viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Registrar diagnóstico',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Documenta la causa raíz detectada y las acciones técnicas aplicadas.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (_inlineError != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _inlineError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              enabled: !_isSaving,
              minLines: 4,
              maxLines: 7,
              maxLength: 2000,
              decoration: const InputDecoration(
                labelText: 'Diagnóstico técnico',
                hintText:
                    'Ej. Se reemplazó cable de alimentación defectuoso y se verificó voltaje...',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Ingresa el diagnóstico técnico';
                }
                if (trimmed.length < 5) {
                  return 'El diagnóstico debe tener al menos 5 caracteres';
                }
                if (trimmed.length > 2000) {
                  return 'El diagnóstico no puede superar los 2000 caracteres';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isSaving ? null : () => Navigator.of(context).pop(false),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _isSaving ? null : _submit,
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          )
                        : const Text('Guardar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
