import 'package:incidencias_app/features/incidencias/domain/estado_incidencia.dart';
import 'package:incidencias_app/features/incidencias/domain/prioridad.dart';
import 'package:incidencias_app/features/incidencias/domain/usuario_resumen.dart';

class Incidencia {
  const Incidencia({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.prioridad,
    required this.estado,
    required this.creadoPor,
    required this.createdAt,
    required this.updatedAt,
    this.diagnostico,
    this.tecnicoAsignado,
  });

  factory Incidencia.fromJson(Map<String, dynamic> json) {
    final rawCreadoPor = json['creadoPor'];
    final rawTecnico = json['tecnicoAsignado'];
    final rawDiagnostico = json['diagnostico']?.toString();

    return Incidencia(
      id: json['id']?.toString() ?? '',
      titulo: json['titulo']?.toString() ?? '',
      descripcion: json['descripcion']?.toString() ?? '',
      prioridad: Prioridad.fromApi(json['prioridad']?.toString() ?? 'MEDIA'),
      estado:
          EstadoIncidencia.fromApi(json['estado']?.toString() ?? 'ABIERTA'),
      diagnostico: rawDiagnostico,
      creadoPor: rawCreadoPor is Map<String, dynamic>
          ? UsuarioResumen.fromJson(rawCreadoPor)
          : const UsuarioResumen(id: '', nombre: 'Usuario', email: ''),
      tecnicoAsignado: rawTecnico is Map<String, dynamic>
          ? UsuarioResumen.fromJson(rawTecnico)
          : null,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  final String id;
  final String titulo;
  final String descripcion;
  final Prioridad prioridad;
  final EstadoIncidencia estado;
  final String? diagnostico;
  final UsuarioResumen creadoPor;
  final UsuarioResumen? tecnicoAsignado;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get estaResuelta => estado == EstadoIncidencia.resuelta;
  bool get sinAsignar => tecnicoAsignado == null;
  bool get tieneDiagnostico =>
      diagnostico != null && diagnostico!.trim().isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is Incidencia &&
        other.id == id &&
        other.titulo == titulo &&
        other.descripcion == descripcion &&
        other.prioridad == prioridad &&
        other.estado == estado &&
        other.diagnostico == diagnostico &&
        other.creadoPor == creadoPor &&
        other.tecnicoAsignado == tecnicoAsignado &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        titulo,
        descripcion,
        prioridad,
        estado,
        diagnostico,
        creadoPor,
        tecnicoAsignado,
        createdAt,
        updatedAt,
      );
}
