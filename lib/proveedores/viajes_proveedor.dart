import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../servicios/api_viajes.dart';
import '../modelos/viaje_model.dart';

// 🔹 Proveedor de viajes del usuario actual (pasajero o conductor)
final viajesProvider = FutureProvider<List<Viaje>>((ref) async {
  return await ApiViajes.obtenerMisViajes();
});
