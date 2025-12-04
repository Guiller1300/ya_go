class Viaje {
  final int? idViaje;
  final String? idPasajero;
  final String? idConductor;
  final String? telefonoCliente;
  final double origenLat;
  final double origenLng;
  final double destinoLat;
  final double destinoLng;
  final double distanciaKm;
  final int duracionMin;
  final double costo;
  final String? estado;
  final DateTime? fechaSolicitud;
  final String? nombrePasajero;
  final String? nombreConductor;
  final String? fotoPasajero;
  final String? fotoConductor;

  /// Parsea una fecha del servidor manteniendo la hora del servidor
  /// Convierte la fecha a un DateTime local sin aplicar conversiones de zona horaria
  static DateTime? _parseFechaServidor(String? fechaStr) {
    if (fechaStr == null) return null;

    try {
      // Parsear la fecha
      DateTime fecha = DateTime.parse(fechaStr);

      // Si es UTC, convertir a hora local del servidor (Nicaragua, UTC-6)
      if (fecha.isUtc) {
        // Restar 6 horas para convertir de UTC a hora de Nicaragua
        fecha = fecha.subtract(const Duration(hours: 6));
      }

      // Retornar como DateTime local (sin zona horaria) para evitar conversiones adicionales
      return DateTime(
        fecha.year,
        fecha.month,
        fecha.day,
        fecha.hour,
        fecha.minute,
        fecha.second,
        fecha.millisecond,
        fecha.microsecond,
      );
    } catch (e) {
      return null;
    }
  }

  Viaje({
    this.idViaje,
    this.idPasajero,
    this.idConductor,
    this.telefonoCliente,
    required this.origenLat,
    required this.origenLng,
    required this.destinoLat,
    required this.destinoLng,
    required this.distanciaKm,
    required this.duracionMin,
    required this.costo,
    this.estado,
    this.fechaSolicitud,
    this.nombrePasajero,
    this.nombreConductor,
    this.fotoPasajero,
    this.fotoConductor,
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
    idViaje: json['IdViaje'] ?? json['idViaje'],
    idPasajero: json['IdPasajero'] ?? json['idPasajero'],
    idConductor: json['IdConductor'] ?? json['idConductor'],
    // Mapear teléfono del cliente desde el objeto Pasajero si existe
    telefonoCliente: json['Pasajero'] != null
        ? (json['Pasajero']['PhoneNumber'] ??
            json['Pasajero']['phoneNumber'] ??
            json['Pasajero']['Telefono'] ??
            json['Pasajero']['telefono'])
        : json['pasajero'] != null
            ? (json['pasajero']['PhoneNumber'] ??
                json['pasajero']['phoneNumber'] ??
                json['pasajero']['Telefono'] ??
                json['pasajero']['telefono'])
            : json['TelefonoCliente'] ??
                json['telefonoCliente'] ??
                json['telefono_cliente'] ??
                json['telefono'],
    origenLat: (json['OrigenLat'] ?? json['origenLat'] ?? 0).toDouble(),
    origenLng: (json['OrigenLng'] ?? json['origenLng'] ?? 0).toDouble(),
    destinoLat: (json['DestinoLat'] ?? json['destinoLat'] ?? 0).toDouble(),
    destinoLng: (json['DestinoLng'] ?? json['destinoLng'] ?? 0).toDouble(),
    distanciaKm: (json['DistanciaKm'] ?? json['distanciaKm'] ?? 0).toDouble(),
    duracionMin: (json['DuracionMin'] ?? json['duracionMin'] ?? 0).toInt(),
    costo: (json['Costo'] ?? json['costo'] ?? 0).toDouble(),
    estado: json['Estado'] ?? json['estado'],
    fechaSolicitud: _parseFechaServidor(
      json['FechaSolicitud'] ?? json['fechaSolicitud'],
    ),
    nombrePasajero: json['Pasajero'] != null
        ? (json['Pasajero']['Nombre'] ?? json['Pasajero']['nombre'])
        : json['pasajero'] != null
        ? (json['pasajero']['Nombre'] ?? json['pasajero']['nombre'])
        : null,
    nombreConductor: json['Conductor'] != null
        ? (json['Conductor']['Nombre'] ?? json['Conductor']['nombre'])
        : json['conductor'] != null
        ? (json['conductor']['Nombre'] ?? json['conductor']['nombre'])
        : null,
    fotoPasajero: json['Pasajero'] != null
        ? (json['Pasajero']['FotoUrl'] ?? json['Pasajero']['fotoUrl'])
        : json['pasajero'] != null
        ? (json['pasajero']['FotoUrl'] ?? json['pasajero']['fotoUrl'])
        : null,
    fotoConductor: json['Conductor'] != null
        ? (json['Conductor']['FotoUrl'] ?? json['Conductor']['fotoUrl'])
        : json['conductor'] != null
        ? (json['conductor']['FotoUrl'] ?? json['conductor']['fotoUrl'])
        : null,
  );
}
