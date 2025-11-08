class Calificacion {
  int? idCalificacion;
  int idViaje;
  String idUsuario;
  int puntuacion;
  String? comentario;

  Calificacion({
    this.idCalificacion,
    required this.idViaje,
    required this.idUsuario,
    required this.puntuacion,
    this.comentario,
  });

  Map<String, dynamic> toJson() => {
    "idViaje": idViaje,
    "idUsuario": idUsuario,
    "puntuacion": puntuacion,
    "comentario": comentario,
  };
}
