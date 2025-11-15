class Calificacion {
  final int? idCalificacion;
  final int idViaje;
  final int puntuacion;
  final String? comentario;

  Calificacion({
    this.idCalificacion,
    required this.idViaje,
    required this.puntuacion,
    this.comentario,
  });

  Map<String, dynamic> toJson() => {
        'idViaje': idViaje,
        'puntuacion': puntuacion,
        if (comentario != null && comentario!.isNotEmpty)
          'comentario': comentario,
      };
}
