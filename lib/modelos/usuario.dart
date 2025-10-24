class Usuario {
  final String id;
  final String email;
  final String? nombre;
  final String? apellido;
  final String? telefono;
  final List<String> roles;

  Usuario({
    required this.id,
    required this.email,
    this.nombre,
    this.apellido,
    this.telefono,
    required this.roles,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      nombre: json['nombre'],
      apellido: json['apellido'],
      telefono: json['phoneNumber'],
      roles: List<String>.from(json['roles'] ?? []),
    );
  }
}
