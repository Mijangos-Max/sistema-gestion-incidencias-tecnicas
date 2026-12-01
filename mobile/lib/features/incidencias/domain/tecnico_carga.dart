class TecnicoCarga {
  const TecnicoCarga({
    required this.id,
    required this.nombre,
    required this.email,
    required this.incidenciasActivas,
  });

  factory TecnicoCarga.fromJson(Map<String, dynamic> json) {
    final rawCarga = json['incidenciasActivas'];
    return TecnicoCarga(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      incidenciasActivas: rawCarga is num
          ? rawCarga.toInt()
          : int.tryParse(rawCarga?.toString() ?? '0') ?? 0,
    );
  }

  final String id;
  final String nombre;
  final String email;
  final int incidenciasActivas;
}
