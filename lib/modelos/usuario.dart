class Usuario {
  final String id;
  final String nombre;
  final String apellido;
  final String userName;
  final String email;
  final String phoneNumber;
  final List<String> roles;

  Usuario({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.userName,
    required this.email,
    required this.phoneNumber,
    required this.roles,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'],
      nombre: json['nombre'],
      apellido: json['apellido'],
      userName: json['userName'],
      email: json['email'],
      phoneNumber: json['phoneNumber'],
      roles: List<String>.from(json['roles']),
    );
  }
}
