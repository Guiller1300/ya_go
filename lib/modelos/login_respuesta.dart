import 'usuario.dart'; // si lo tienes separado

class LoginRespuesta {
  final String token;
  final Usuario usuario;

  LoginRespuesta({required this.token, required this.usuario});

  factory LoginRespuesta.fromJson(Map<String, dynamic> json) {
    return LoginRespuesta(
      token: json['token'],
      usuario: Usuario.fromJson(json['usuario']),
    );
  }
}
