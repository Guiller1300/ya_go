class Usuario {
  final String id;
  final String email;
  final String? nombre;
  final String? apellido;
  final String? telefono;
  final String? fotoUrl;
  final List<String> roles;

  Usuario({
    required this.id,
    required this.email,
    this.nombre,
    this.apellido,
    this.telefono,
    this.fotoUrl,
    required this.roles,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'] ?? json['Id'] ?? '',
      email: json['email'] ?? json['Email'] ?? '',
      nombre: json['nombre'] ?? json['Nombre'],
      apellido: json['apellido'] ?? json['Apellido'],
      telefono: json['telefono'] ?? json['phoneNumber'] ?? json['PhoneNumber'],
      fotoUrl: json['fotoUrl'] ?? json['FotoUrl'],
      roles: List<String>.from(json['roles'] ?? json['Roles'] ?? []),
    );
  }

  Usuario copyWith({
    String? id,
    String? email,
    String? nombre,
    String? apellido,
    String? telefono,
    String? fotoUrl,
    List<String>? roles,
  }) {
    return Usuario(
      id: id ?? this.id,
      email: email ?? this.email,
      nombre: nombre ?? this.nombre,
      apellido: apellido ?? this.apellido,
      telefono: telefono ?? this.telefono,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      roles: roles ?? this.roles,
    );
  }
}
