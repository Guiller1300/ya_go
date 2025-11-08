class Viaje {
  final String? idPasajero;
  final String? idConductor;
  final double origenLat;
  final double origenLng;
  final double destinoLat;
  final double destinoLng;
  final double distanciaKm;
  final int duracionMin;
  final double costo;
  final String? estado;
  final DateTime? fechaSolicitud;

  Viaje({
    this.idPasajero,
    this.idConductor,
    required this.origenLat,
    required this.origenLng,
    required this.destinoLat,
    required this.destinoLng,
    required this.distanciaKm,
    required this.duracionMin,
    required this.costo,
    this.estado,
    this.fechaSolicitud,
  });

  Map<String, dynamic> toJson() => {
    'OrigenLat': origenLat,
    'OrigenLng': origenLng,
    'DestinoLat': destinoLat,
    'DestinoLng': destinoLng,
    'DistanciaKm': distanciaKm,
    'DuracionMin': duracionMin,
    'Costo': costo,
  };

  factory Viaje.fromJson(Map<String, dynamic> json) => Viaje(
    idPasajero: json['IdPasajero'],
    idConductor: json['IdConductor'],
    origenLat: (json['OrigenLat'] ?? 0).toDouble(),
    origenLng: (json['OrigenLng'] ?? 0).toDouble(),
    destinoLat: (json['DestinoLat'] ?? 0).toDouble(),
    destinoLng: (json['DestinoLng'] ?? 0).toDouble(),
    distanciaKm: (json['DistanciaKm'] ?? 0).toDouble(),
    duracionMin: (json['DuracionMin'] ?? 0).toInt(),
    costo: (json['Costo'] ?? 0).toDouble(),
    estado: json['Estado'],
    fechaSolicitud: json['FechaSolicitud'] != null
        ? DateTime.parse(json['FechaSolicitud'])
        : null,
  );
}
