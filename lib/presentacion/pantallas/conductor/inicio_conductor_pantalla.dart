import 'dart:async';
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
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _cargarViajesPendientes();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _cargarViajesPendientes() async {
    if (!_estaOnline) return;

    // Solo mostrar loading en la primera carga
    final esPolling = _viajesPendientes.isNotEmpty;
    if (!esPolling) {
      setState(() => _cargando = true);
    }

    try {
      final viajes = await ApiConductor.obtenerViajesPendientes();
      if (mounted) {
        setState(() {
          _viajesPendientes = viajes;
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al cargar viajes: $e')));
      }
    }
  }

  void _iniciarPolling() {
    // Cancelar timer anterior si existe
    _pollingTimer?.cancel();

    // Iniciar polling cada 5 segundos
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_estaOnline && mounted) {
        _cargarViajesPendientes();
      }
    });
  }

  void _detenerPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  void _toggleOnline() {
    setState(() => _estaOnline = !_estaOnline);
    if (_estaOnline) {
      _cargarViajesPendientes();
      _iniciarPolling();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🟢 Ahora estás en línea. Recibirás notificaciones de nuevos viajes'),
            backgroundColor: Colors.redAccent,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      _detenerPolling();
      setState(() => _viajesPendientes = []);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('🔴 Ahora estás fuera de línea'),
            backgroundColor: Colors.grey.shade600,
            duration: const Duration(seconds: 2),
          ),
        );
      }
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
        title: const Text('Modo Conductor', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.redAccent,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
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
            decoration: BoxDecoration(
              color: _estaOnline ? Colors.red.shade50 : Colors.grey.shade100,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  _estaOnline ? Icons.circle : Icons.circle_outlined,
                  color: _estaOnline ? Colors.redAccent : Colors.grey,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  _estaOnline ? 'En línea' : 'Fuera de línea',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _estaOnline ? Colors.redAccent : Colors.grey,
                  ),
                ),
                const Spacer(),
                Switch(
                  value: _estaOnline,
                  onChanged: (value) => _toggleOnline(),
                  activeTrackColor: Colors.red.shade200,
                  activeColor: Colors.redAccent,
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
                      const Icon(Icons.straighten, color: Colors.redAccent, size: 18),
                      const SizedBox(width: 8),
                      Text('${viaje.distanciaKm} km', style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 16),
                      const Icon(Icons.access_time, color: Colors.orange, size: 18),
                      const SizedBox(width: 8),
                      Text('${viaje.duracionMin} min', style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 16),
                      const Icon(Icons.attach_money, color: Colors.green, size: 18),
                      const SizedBox(width: 8),
                      Text('\$${viaje.costo}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _aceptarViaje(viaje),
                      icon: const Icon(Icons.check_circle, color: Colors.white),
                      label: const Text('Aceptar Viaje', style: TextStyle(color: Colors.white, fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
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
