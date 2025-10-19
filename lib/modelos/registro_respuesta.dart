class RegistroRespuesta {
  final String mensaje;
  final bool exito;

  RegistroRespuesta({required this.mensaje, required this.exito});

  factory RegistroRespuesta.fromJson(Map<String, dynamic> json) {
    return RegistroRespuesta(
      mensaje: json['mensaje'] ?? '',
      exito: json['exito'] ?? false,
    );
  }
}
