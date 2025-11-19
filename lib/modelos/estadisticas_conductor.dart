class EstadisticasConductor {
  final double calificacion;
  final int totalViajes;
  final String antiguedad;

  EstadisticasConductor({
    required this.calificacion,
    required this.totalViajes,
    required this.antiguedad,
  });

  factory EstadisticasConductor.fromJson(Map<String, dynamic> json) {
    return EstadisticasConductor(
      calificacion: (json['calificacion'] ?? 0.0).toDouble(),
      totalViajes: json['totalViajes'] ?? 0,
      antiguedad: json['antiguedad'] ?? '0 anos',
    );
  }
}
