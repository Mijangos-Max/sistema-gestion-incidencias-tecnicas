import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/features/auth/application/auth_controller.dart';
import 'package:incidencias_app/features/auth/domain/usuario.dart';

class UserHeaderActions extends ConsumerWidget {
  const UserHeaderActions({
    required this.usuario,
    super.key,
  });

  final Usuario usuario;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Tooltip(
          message: '${usuario.nombre} · ${usuario.rol.label}',
          child: Container(
            constraints: const BoxConstraints(maxWidth: 165),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer.withOpacity(0.75),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.account_circle_outlined,
                  size: 16,
                  color: colorScheme.onSecondaryContainer,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    usuario.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Cerrar sesión',
          onPressed: () {
            ref.read(authControllerProvider.notifier).logout();
          },
          icon: const Icon(Icons.logout_rounded),
        ),
      ],
    );
  }
}
