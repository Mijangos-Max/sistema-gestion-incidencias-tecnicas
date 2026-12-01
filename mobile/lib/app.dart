import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incidencias_app/core/router/app_router.dart';
import 'package:incidencias_app/core/theme/app_theme.dart';
import 'package:incidencias_app/features/auth/application/auth_controller.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_filter.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_list_notifier.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_providers.dart';

class IncidenciasApp extends ConsumerWidget {
  const IncidenciasApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<String?>(
      authControllerProvider.select((state) => state.usuario?.id),
      (previous, next) {
        if (previous != next) {
          ref
            ..invalidate(incidenciasFilterProvider)
            ..invalidate(incidenciasListProvider)
            ..invalidate(estadisticasTableroProvider);
        }
      },
    );

    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Gestión de Incidencias',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: router,
      locale: const Locale('es'),
      supportedLocales: const <Locale>[
        Locale('es'),
        Locale('es', 'ES'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
