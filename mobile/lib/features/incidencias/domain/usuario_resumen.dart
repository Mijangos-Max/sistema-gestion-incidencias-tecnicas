class UsuarioResumen {
  const UsuarioResumen({
    required this.id,
    required this.nombre,
    required this.email,
  });

  factory UsuarioResumen.fromJson(Map<String, dynamic> json) {
    return UsuarioResumen(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
    );
  }

  final String id;
  final String nombre;
  final String email;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is UsuarioResumen &&
        other.id == id &&
        other.nombre == nombre &&
        other.email == email;
  }

  @override
  int get hashCode => Object.hash(id, nombre, email);
}
