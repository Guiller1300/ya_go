import 'package:flutter_riverpod/flutter_riverpod.dart';

class EstadoViaje {
  final bool esperando;
  final bool mostrarOverlay;
  final int? idViaje;
  final double? origenLat;
  final double? origenLng;
  final double? destinoLat;
  final double? destinoLng;
  final double? costo;
  const EstadoViaje({
    this.esperando = false,
    this.mostrarOverlay = true,
    this.idViaje,
    this.origenLat,
    this.origenLng,
    this.destinoLat,
    this.destinoLng,
    this.costo,
  });
  EstadoViaje copyWith({
    bool? esperando,
    bool? mostrarOverlay,
    int? idViaje,
    double? origenLat,
    double? origenLng,
    double? destinoLat,
    double? destinoLng,
    double? costo,
  }) => EstadoViaje(
        esperando: esperando ?? this.esperando,
        mostrarOverlay: mostrarOverlay ?? this.mostrarOverlay,
        idViaje: idViaje ?? this.idViaje,
        origenLat: origenLat ?? this.origenLat,
        origenLng: origenLng ?? this.origenLng,
        destinoLat: destinoLat ?? this.destinoLat,
        destinoLng: destinoLng ?? this.destinoLng,
        costo: costo ?? this.costo,
      );
}

class EstadoViajeNotifier extends StateNotifier<EstadoViaje> {
  EstadoViajeNotifier() : super(const EstadoViaje());
  void iniciarEspera({
    required int idViaje,
    required double origenLat,
    required double origenLng,
    required double destinoLat,
    required double destinoLng,
    required double costo,
  }) {
    state = EstadoViaje(
      esperando: true,
      mostrarOverlay: true,
      idViaje: idViaje,
      origenLat: origenLat,
      origenLng: origenLng,
      destinoLat: destinoLat,
      destinoLng: destinoLng,
      costo: costo,
    );
  }
  void finalizar() {
    state = const EstadoViaje();
  }
  void ocultarOverlay() {
    state = state.copyWith(mostrarOverlay: false);
  }
  void mostrarOverlay() {
    state = state.copyWith(mostrarOverlay: true);
  }
}

final estadoViajeProvider =
    StateNotifierProvider<EstadoViajeNotifier, EstadoViaje>((ref) {
  return EstadoViajeNotifier();
});