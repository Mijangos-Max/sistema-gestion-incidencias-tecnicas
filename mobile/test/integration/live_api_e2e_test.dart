import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incidencias_app/core/network/api_exception.dart';
import 'package:incidencias_app/core/storage/token_storage.dart';
import 'package:incidencias_app/features/auth/application/auth_controller.dart';
import 'package:incidencias_app/features/auth/domain/rol.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_list_notifier.dart';
import 'package:incidencias_app/features/incidencias/application/incidencias_providers.dart';
import 'package:incidencias_app/features/incidencias/domain/accion_log.dart';
import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/prioridad.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> saveToken(String token) async {
    _token = token;
  }

  @override
  Future<void> clearToken() async {
    _token = null;
  }
}

void main() {
  const runLiveE2e = bool.fromEnvironment('RUN_LIVE_E2E');
  const defaultPassword = String.fromEnvironment(
    'E2E_PASSWORD',
    defaultValue: 'LocalDev_Incidencias_2026!',
  );
  const passwordSupervisor = String.fromEnvironment(
    'E2E_PASSWORD_SUPERVISOR',
    defaultValue: defaultPassword,
  );
  const passwordTecnico = String.fromEnvironment(
    'E2E_PASSWORD_TECNICO',
    defaultValue: defaultPassword,
  );
  const passwordUsuario = String.fromEnvironment(
    'E2E_PASSWORD_USUARIO',
    defaultValue: defaultPassword,
  );

  setUpAll(() {
    if (runLiveE2e) {
      // Habilita llamadas HTTP reales desde Dio hacia Docker o Railway.
      HttpOverrides.global = null;
    }
  });

  test(
    'Flujo real end-to-end Flutter Riverpod + Dio contra API y PostgreSQL (USUARIO -> SUPERVISOR -> TECNICO -> SUPERVISOR)',
    () async {
      final storage = _InMemoryTokenStorage();
      final container = ProviderContainer(
        overrides: <Override>[
          tokenStorageProvider.overrideWithValue(storage),
        ],
      );
      addTearDown(container.dispose);

      // Espera la restauración inicial sin token -> unauthenticated
      await container.read(authControllerProvider.notifier).restoreSession();
      expect(container.read(authControllerProvider).isUnauthenticated, isTrue);

      // 1. USUARIO inicia sesión y crea una incidencia real
      final loginUsuarioOk = await container
          .read(authControllerProvider.notifier)
          .login(email: 'usuario1@incidencias.dev', password: passwordUsuario);
      expect(loginUsuarioOk, isTrue);
      expect(
        container.read(authControllerProvider).usuario?.rol,
        Rol.usuario,
      );

      final creada = await container.read(incidenciaActionsProvider).crearIncidencia(
            titulo: 'Verificación E2E móvil con API en vivo',
            descripcion:
                'Ticket creado desde el contenedor Riverpod real de Flutter contra PostgreSQL.',
            prioridad: Prioridad.alta,
          );
      expect(creada.estado, EstadoIncidencia.abierta);
      expect(creada.prioridad, Prioridad.alta);

      final listaUsuario = await container.read(incidenciasListProvider.future);
      expect(
        listaUsuario.items.any((item) => item.id == creada.id),
        isTrue,
      );

      await container.read(authControllerProvider.notifier).logout();

      // 2. SUPERVISOR inicia sesión, consulta estadísticas, técnicos y asigna a tecnico1
      final loginSupOk = await container
          .read(authControllerProvider.notifier)
          .login(
            email: 'supervisor@incidencias.dev',
            password: passwordSupervisor,
          );
      expect(loginSupOk, isTrue);
      expect(
        container.read(authControllerProvider).usuario?.rol,
        Rol.supervisor,
      );

      final stats = await container.read(estadisticasTableroProvider.future);
      expect(stats.total, greaterThanOrEqualTo(1));

      final tecnicos = await container.read(tecnicosDisponiblesProvider.future);
      final tecnico1 = tecnicos.firstWhere(
        (t) => t.email == 'tecnico1@incidencias.dev',
      );

      final asignada = await container.read(incidenciaActionsProvider).asignarTecnico(
            incidenciaId: creada.id,
            tecnicoId: tecnico1.id,
          );
      expect(asignada.tecnicoAsignado?.id, tecnico1.id);

      await container.read(authControllerProvider.notifier).logout();

      // 3. TECNICO atiende, registra diagnóstico, comenta y resuelve
      final loginTecOk = await container
          .read(authControllerProvider.notifier)
          .login(email: 'tecnico1@incidencias.dev', password: passwordTecnico);
      expect(loginTecOk, isTrue);
      expect(
        container.read(authControllerProvider).usuario?.rol,
        Rol.tecnico,
      );

      final enProceso = await container.read(incidenciaActionsProvider).cambiarEstado(
            incidenciaId: creada.id,
            nuevoEstado: EstadoIncidencia.enProceso,
          );
      expect(enProceso.estado, EstadoIncidencia.enProceso);

      final conDiag = await container
          .read(incidenciaActionsProvider)
          .registrarDiagnostico(
            incidenciaId: creada.id,
            diagnostico: 'Integración móvil-backend verificada de extremo a extremo.',
          );
      expect(conDiag.diagnostico, contains('extremo a extremo'));

      await container.read(incidenciaActionsProvider).agregarComentario(
            incidenciaId: creada.id,
            comentario: 'Comentario registrado desde el cliente Flutter.',
          );

      final resuelta = await container.read(incidenciaActionsProvider).cambiarEstado(
            incidenciaId: creada.id,
            nuevoEstado: EstadoIncidencia.resuelta,
          );
      expect(resuelta.estado, EstadoIncidencia.resuelta);

      final logs = await container.read(incidenciaLogsProvider(creada.id).future);
      expect(
        logs.map((l) => l.accion).toList(),
        <AccionLog>[
          AccionLog.creacion,
          AccionLog.asignacion,
          AccionLog.cambioEstado,
          AccionLog.diagnostico,
          AccionLog.comentario,
          AccionLog.cambioEstado,
        ],
      );

      await container.read(authControllerProvider.notifier).logout();

      // 4. SUPERVISOR ejecuta borrado lógico (limpieza del ticket de prueba) y confirma 404 posterior
      await container.read(authControllerProvider.notifier).login(
            email: 'supervisor@incidencias.dev',
            password: passwordSupervisor,
          );
      await container
          .read(incidenciaActionsProvider)
          .eliminarIncidencia(creada.id);

      await expectLater(
        container.read(incidenciaDetalleProvider(creada.id).future),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    },
    skip: !runLiveE2e
        ? 'Activar con --dart-define=RUN_LIVE_E2E=true contra API activa'
        : false,
  );
}
