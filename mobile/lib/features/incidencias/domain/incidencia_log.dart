import 'package:incidencias_app/features/auth/domain/rol.dart';
import 'package:incidencias_app/features/incidencias/domain/accion_log.dart';
import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';

class UsuarioLog {
  const UsuarioLog({
    required this.id,
    required this.nombre,
    required this.rol,
  });

  factory UsuarioLog.fromJson(Map<String, dynamic> json) {
    return UsuarioLog(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? 'Usuario',
      rol: Rol.fromApi(json['rol']?.toString() ?? 'USUARIO'),
    );
  }

  final String id;
  final String nombre;
  final Rol rol;
}

class IncidenciaLog {
  const IncidenciaLog({
    required this.id,
    required this.accion,
    required this.descripcion,
    required this.usuario,
    required this.createdAt,
    this.estadoAnterior,
    this.estadoNuevo,
  });

  factory IncidenciaLog.fromJson(Map<String, dynamic> json) {
    final rawUsuario = json['usuario'];
    return IncidenciaLog(
      id: json['id']?.toString() ?? '',
      accion: AccionLog.fromApi(json['accion']?.toString() ?? 'COMENTARIO'),
      descripcion: json['descripcion']?.toString() ?? '',
      estadoAnterior:
          EstadoIncidencia.tryFromApi(json['estadoAnterior']?.toString()),
      estadoNuevo:
          EstadoIncidencia.tryFromApi(json['estadoNuevo']?.toString()),
      usuario: rawUsuario is Map<String, dynamic>
          ? UsuarioLog.fromJson(rawUsuario)
          : const UsuarioLog(id: '', nombre: 'Sistema', rol: Rol.usuario),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  final String id;
  final AccionLog accion;
  final String descripcion;
  final EstadoIncidencia? estadoAnterior;
  final EstadoIncidencia? estadoNuevo;
  final UsuarioLog usuario;
  final DateTime createdAt;
}
