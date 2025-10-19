// login_solicitud.dart

/// Clase que representa los datos enviados al backend para iniciar sesión.
/// Debe coincidir con el modelo que espera tu API (.NET o similar).
class LoginSolicitud {
  final String usuario;
  final String contrasena;

  LoginSolicitud({required this.usuario, required this.contrasena});

  /// Convierte esta clase a un mapa JSON para enviar al backend.
  Map<String, dynamic> toJson() {
    return {'usuario': usuario, 'contrasena': contrasena};
  }
}
