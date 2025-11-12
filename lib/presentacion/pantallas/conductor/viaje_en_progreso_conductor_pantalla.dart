import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../servicios/api_conductor.dart';
import '../../../modelos/viaje_model.dart';

class ViajeEnProgresoConductorPantalla extends StatefulWidget {
  final Viaje viaje;

  const ViajeEnProgresoConductorPantalla({super.key, required this.viaje});

  @override
  State<ViajeEnProgresoConductorPantalla> createState() =>
      _ViajeEnProgresoConductorPantallaState();
}

class _ViajeEnProgresoConductorPantallaState
    extends State<ViajeEnProgresoConductorPantalla> {
  bool _cargando = false;

  Future<void> _finalizarViaje() async {
    if (widget.viaje.idViaje == null) return;

    setState(() => _cargando = true);
    final resultado = await ApiConductor.finalizarViaje(widget.viaje.idViaje!);

    setState(() => _cargando = false);

    if (resultado['exito'] == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Viaje finalizado exitosamente')),
      );
      context.go('/conductor/inicio');
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resultado['mensaje'] ?? 'Error al finalizar viaje'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Viaje en Progreso'),
        backgroundColor: Colors.blue,
        automaticallyImplyLeading: false, // No back button
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Trip status
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.directions_car,
                    color: Colors.blue,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Viaje en Progreso',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Trip details
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Detalles del Viaje',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Origin
                      Row(
                        children: [
                          const Icon(Icons.location_on, color: Colors.red),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Origen',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'Lat: ${widget.viaje.origenLat.toStringAsFixed(4)}, Lng: ${widget.viaje.origenLng.toStringAsFixed(4)}',
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const Divider(height: 24),

                      // Destination
                      Row(
                        children: [
                          const Icon(Icons.flag, color: Colors.blue),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Destino',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'Lat: ${widget.viaje.destinoLat.toStringAsFixed(4)}, Lng: ${widget.viaje.destinoLng.toStringAsFixed(4)}',
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const Divider(height: 24),

                      // Trip info
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Icon(Icons.straighten, color: Colors.green),
                              Text('${widget.viaje.distanciaKm} km'),
                            ],
                          ),
                          Column(
                            children: [
                              const Icon(
                                Icons.access_time,
                                color: Colors.orange,
                              ),
                              Text('${widget.viaje.duracionMin} min'),
                            ],
                          ),
                          Column(
                            children: [
                              const Icon(
                                Icons.attach_money,
                                color: Colors.green,
                              ),
                              Text('\$${widget.viaje.costo}'),
                            ],
                          ),
                        ],
                      ),

                      const Spacer(),

                      // Navigation hint
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.navigation, color: Colors.blue),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Sigue las indicaciones del mapa para llegar al destino',
                                style: TextStyle(color: Colors.grey.shade700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // End trip button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _cargando ? null : _finalizarViaje,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _cargando
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Finalizar Viaje',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
