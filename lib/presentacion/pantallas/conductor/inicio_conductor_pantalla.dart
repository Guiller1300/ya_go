import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../servicios/api_conductor.dart';
import '../../../modelos/viaje_model.dart';
import '../../../proveedores/usuario_proveedor.dart';

class InicioConductorPantalla extends ConsumerStatefulWidget {
  const InicioConductorPantalla({super.key});

  @override
  ConsumerState<InicioConductorPantalla> createState() =>
      _InicioConductorPantallaState();
}

class _InicioConductorPantallaState
    extends ConsumerState<InicioConductorPantalla> {
  bool _estaOnline = false;
  List<Viaje> _viajesPendientes = [];
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    _cargarViajesPendientes();
  }

  Future<void> _cargarViajesPendientes() async {
    if (!_estaOnline) return;

    setState(() => _cargando = true);
    try {
      final viajes = await ApiConductor.obtenerViajesPendientes();
      setState(() => _viajesPendientes = viajes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al cargar viajes: $e')));
      }
    } finally {
      setState(() => _cargando = false);
    }
  }

  void _toggleOnline() {
    setState(() => _estaOnline = !_estaOnline);
    if (_estaOnline) {
      _cargarViajesPendientes();
    } else {
      setState(() => _viajesPendientes = []);
    }
  }

  Future<void> _aceptarViaje(Viaje viaje) async {
    if (viaje.idViaje == null) return;
    final resultado = await ApiConductor.aceptarViaje(viaje.idViaje!);

    if (resultado['exito'] == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Viaje aceptado')));
      // Navigate to trip details or map
      context.push('/conductor/viaje_aceptado', extra: viaje);
      _cargarViajesPendientes(); // Refresh list
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resultado['mensaje'] ?? 'Error al aceptar viaje'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(usuarioProveedor);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modo Conductor'),
        backgroundColor: Colors.green,
        actions: [
          TextButton.icon(
            onPressed: () => context.go('/inicio'),
            icon: const Icon(Icons.person, color: Colors.white),
            label: const Text('Cliente', style: TextStyle(color: Colors.white)),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              // TODO: Implement logout
              context.go('/inicio_sesion');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Online/Offline Toggle
          Container(
            padding: const EdgeInsets.all(16),
            color: _estaOnline ? Colors.green.shade50 : Colors.grey.shade100,
            child: Row(
              children: [
                Icon(
                  _estaOnline ? Icons.circle : Icons.circle_outlined,
                  color: _estaOnline ? Colors.green : Colors.grey,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  _estaOnline ? 'En línea' : 'Fuera de línea',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _estaOnline ? Colors.green : Colors.grey,
                  ),
                ),
                const Spacer(),
                Switch(
                  value: _estaOnline,
                  onChanged: (value) => _toggleOnline(),
                  activeColor: Colors.green,
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: _estaOnline
                ? _buildViajesPendientes()
                : _buildOfflineMessage(),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineMessage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.offline_bolt, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'Estás fuera de línea',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Activa el modo en línea para recibir viajes',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildViajesPendientes() {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_viajesPendientes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.directions_car, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No hay viajes disponibles',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Los viajes aparecerán aquí cuando estén disponibles',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _cargarViajesPendientes,
      child: ListView.builder(
        itemCount: _viajesPendientes.length,
        itemBuilder: (context, index) {
          final viaje = _viajesPendientes[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Origen: (${viaje.origenLat.toStringAsFixed(4)}, ${viaje.origenLng.toStringAsFixed(4)})',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.flag, color: Colors.blue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Destino: (${viaje.destinoLat.toStringAsFixed(4)}, ${viaje.destinoLng.toStringAsFixed(4)})',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.straighten, color: Colors.green),
                      const SizedBox(width: 8),
                      Text('${viaje.distanciaKm} km'),
                      const SizedBox(width: 16),
                      const Icon(Icons.access_time, color: Colors.orange),
                      const SizedBox(width: 8),
                      Text('${viaje.duracionMin} min'),
                      const SizedBox(width: 16),
                      const Icon(Icons.attach_money, color: Colors.green),
                      const SizedBox(width: 8),
                      Text('\$${viaje.costo}'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _aceptarViaje(viaje),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          child: const Text('Aceptar Viaje'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {
                          // TODO: Show trip details
                        },
                        child: const Text('Ver Detalles'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
