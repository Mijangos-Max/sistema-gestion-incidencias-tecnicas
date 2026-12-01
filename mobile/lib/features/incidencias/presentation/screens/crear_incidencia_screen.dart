import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/core/widgets/incidencia_badges.dart';
import 'package:incidencias_app/core/widgets/responsive_body.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_providers.dart';
import 'package:incidencias_app/features/incidencias/domain/prioridad.dart';

class CrearIncidenciaScreen extends ConsumerStatefulWidget {
  const CrearIncidenciaScreen({super.key});

  @override
  ConsumerState<CrearIncidenciaScreen> createState() =>
      _CrearIncidenciaScreenState();
}

class _CrearIncidenciaScreenState extends ConsumerState<CrearIncidenciaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();
  Prioridad _prioridad = Prioridad.media;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await ref.read(incidenciaActionsProvider).crearIncidencia(
            titulo: _tituloController.text.trim(),
            descripcion: _descripcionController.text.trim(),
            prioridad: _prioridad,
          );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Incidencia registrada correctamente.'),
          ),
        );

      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/incidencias');
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'No se pudo registrar la incidencia. Intenta nuevamente.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva incidencia'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ResponsiveBody(
            maxWidth: 680,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        'Describe el problema técnico',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Proporciona detalles claros para agilizar el diagnóstico y la asignación.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        key: const Key('crear_titulo_field'),
                        controller: _tituloController,
                        enabled: !(_isSubmitting),
                        textInputAction: TextInputAction.next,
                        maxLength: 120,
                        decoration: const InputDecoration(
                          labelText: 'Título de la incidencia',
                          hintText: 'Ej. No enciende el monitor del puesto 12',
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Ingresa un título para la incidencia';
                          }
                          if (trimmed.length < 5) {
                            return 'El título debe tener al menos 5 caracteres';
                          }
                          if (trimmed.length > 120) {
                            return 'El título no puede superar los 120 caracteres';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Nivel de prioridad',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final option in Prioridad.values)
                            ChoiceChip(
                              avatar: Icon(
                                PrioridadChip.iconFor(option),
                                size: 16,
                              ),
                              label: Text(option.label),
                              selected: _prioridad == option,
                              onSelected: _isSubmitting
                                  ? null
                                  : (_) {
                                      setState(() {
                                        _prioridad = option;
                                      });
                                    },
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        key: const Key('crear_descripcion_field'),
                        controller: _descripcionController,
                        enabled: !_isSubmitting,
                        minLines: 4,
                        maxLines: 8,
                        maxLength: 2000,
                        decoration: const InputDecoration(
                          labelText: 'Descripción detallada',
                          hintText:
                              'Explica qué sucede, desde cuándo ocurre y qué equipo o área está afectado...',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Ingresa una descripción del problema';
                          }
                          if (trimmed.length < 10) {
                            return 'La descripción debe tener al menos 10 caracteres';
                          }
                          if (trimmed.length > 2000) {
                            return 'La descripción no puede superar los 2000 caracteres';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        key: const Key('crear_submit_button'),
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                ),
                              )
                            : const Icon(Icons.send_rounded),
                        label: Text(
                          _isSubmitting
                              ? 'Registrando...'
                              : 'Registrar incidencia',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
