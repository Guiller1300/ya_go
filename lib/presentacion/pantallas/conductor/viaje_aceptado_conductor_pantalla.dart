import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../modelos/viaje_model.dart';
import '../../../servicios/api_conductor.dart';

class ViajeAceptadoConductorPantalla extends StatefulWidget {
  final Viaje viaje;

  const ViajeAceptadoConductorPantalla({super.key, required this.viaje});

  @override
  State<ViajeAceptadoConductorPantalla> createState() =>
      _ViajeAceptadoConductorPantallaState();
}

class _ViajeAceptadoConductorPantallaState
    extends State<ViajeAceptadoConductorPantalla> {
  bool _cargando = false;

  Future<void> _iniciarViaje() async {
    if (widget.viaje.idViaje == null) return;

    setState(() => _cargando = true);
    // TODO: Implement start trip API call when available
    // For now, just navigate to in-progress screen
    if (mounted) {
      context.push('/conductor/viaje_en_progreso', extra: widget.viaje);
    }
    setState(() => _cargando = false);
  }

  Future<void> _finalizarViaje() async {
    if (widget.viaje.idViaje == null) return;

    setState(() => _cargando = true);
    final resultado = await ApiConductor.finalizarViaje(widget.viaje.idViaje!);

    setState(() => _cargando = false);

    if (resultado['exito'] == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Viaje finalizado')));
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
        title: const Text('Viaje Aceptado'),
        backgroundColor: Colors.green,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Trip status
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 24),
                  const SizedBox(width: 12),
                  const Text(
                    'Viaje Aceptado',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Trip details
            const Text(
              'Detalles del Viaje',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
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
                            const Icon(Icons.access_time, color: Colors.orange),
                            Text('${widget.viaje.duracionMin} min'),
                          ],
                        ),
                        Column(
                          children: [
                            const Icon(Icons.attach_money, color: Colors.green),
                            Text('\$${widget.viaje.costo}'),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _cargando ? null : _iniciarViaje,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _cargando
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Iniciar Viaje'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _cargando ? null : _finalizarViaje,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Colors.red),
                    ),
                    child: const Text(
                      'Finalizar Viaje',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Back button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => context.go('/conductor/inicio'),
                child: const Text('Volver al Inicio'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
