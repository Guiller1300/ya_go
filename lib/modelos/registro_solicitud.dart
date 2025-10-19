class RegistroSolicitud {
  final String nombre;
  final String apellido;
  final String correo;
  final String contrasena;
  final String confirmarContrasena;
  final String telefono;
  final String nombreUsuario;

  RegistroSolicitud({
    required this.nombre,
    required this.apellido,
    required this.correo,
    required this.contrasena,
    required this.confirmarContrasena,
    required this.telefono,
    required this.nombreUsuario,
  });

  Map<String, dynamic> toJson() => {
    'nombre': nombre,
    'apellido': apellido,
    'correo': correo,
    'contrasena': contrasena,
    'confirmarContrasena': confirmarContrasena,
    'telefono': telefono,
    'nombreUsuario': nombreUsuario,
  };
}
