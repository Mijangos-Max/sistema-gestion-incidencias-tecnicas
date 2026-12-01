enum Rol {
  usuario('USUARIO', 'Usuario', '/incidencias'),
  tecnico('TECNICO', 'Técnico', '/incidencias'),
  supervisor('SUPERVISOR', 'Supervisor', '/tablero');

  const Rol(this.apiValue, this.label, this.homeRoute);

  final String apiValue;
  final String label;
  final String homeRoute;

  static Rol fromApi(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final value in Rol.values) {
      if (value.apiValue == normalized) {
        return value;
      }
    }
    return Rol.usuario;
  }
}
