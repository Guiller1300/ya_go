import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../servicios/api_conductor.dart';
import '../../../modelos/viaje_model.dart';
import '../../../proveedores/usuario_proveedor.dart';
import '../../../configuracion/app_config.dart';
import '../../widgets/menu_lateral_conductor_widget.dart';
import '../../../servicios/servicio_verificacion.dart';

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

  // 📍 Map variables
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final Completer<GoogleMapController> _mapController = Completer();
  LatLng _posicionConductor = const LatLng(12.136389, -86.251389);
  bool _cargandoUbicacion = true;
  final Set<Marker> _markers = {};

  // 📊 Statistics
  int _viajesCompletadosHoy = 0;
  double _gananciasHoy = 0.0;
  int _tiempoEnLineaMin = 0;
  Timer? _tiempoEnLineaTimer;

  // 🆕 Permission tracking
  bool _permisosDenegados = false;
  bool _mostrarDialogoPermisos = false;

  @override
  void initState() {
    super.initState();
    _obtenerUbicacionConductor();
    _cargarViajesPendientes();
    _verificarViajeActivo(); // 🔍 Recuperar sesión de viaje si existe
    _cargarEstadisticasHoy(); // 📊 Cargar estadísticas del día
    _cargarTiempoEnLineaGuardado(); // 🕐 Cargar tiempo en línea del día
  }

  // 📊 Cargar estadísticas del día
  Future<void> _cargarEstadisticasHoy() async {
    final resultado = await ApiConductor.obtenerEstadisticasHoy();
    if (mounted) {
      setState(() {
        _viajesCompletadosHoy = resultado['viajesCompletadosHoy'] ?? 0;
        _gananciasHoy = (resultado['gananciasHoy'] ?? 0).toDouble();
      });
    }
  }

  // 🕐 Cargar tiempo en línea guardado del día
  Future<void> _cargarTiempoEnLineaGuardado() async {
    final prefs = await SharedPreferences.getInstance();
    final fechaGuardada = prefs.getString('tiempo_en_linea_fecha');
    final hoy = DateTime.now().toIso8601String().substring(0, 10);

    if (fechaGuardada == hoy) {
      // Es el mismo día, cargar el tiempo acumulado
      final minGuardados = prefs.getInt('tiempo_en_linea_min') ?? 0;
      if (mounted) {
        setState(() {
          _tiempoEnLineaMin = minGuardados;
        });
      }
    } else {
      // Es un nuevo día, reiniciar el contador
      await prefs.setString('tiempo_en_linea_fecha', hoy);
      await prefs.setInt('tiempo_en_linea_min', 0);
      if (mounted) {
        setState(() {
          _tiempoEnLineaMin = 0;
        });
      }
    }
  }

  // 💾 Guardar tiempo en línea
  Future<void> _guardarTiempoEnLinea() async {
    final prefs = await SharedPreferences.getInstance();
    final hoy = DateTime.now().toIso8601String().substring(0, 10);
    await prefs.setString('tiempo_en_linea_fecha', hoy);
    await prefs.setInt('tiempo_en_linea_min', _tiempoEnLineaMin);
  }

  Future<void> _verificarViajeActivo() async {
    final resultado = await ApiConductor.obtenerViajeActual();
    if (!mounted) return;

    if (resultado['exito'] == true && resultado['viaje'] != null) {
      final viajeData = resultado['viaje'];
      final viaje = Viaje.fromJson(viajeData);

      debugPrint(
        '🔄 Recuperando viaje activo: ${viaje.idViaje} - Estado: ${viaje.estado}',
      );

      if (viaje.estado == 'Aceptado') {
        context.go('/conductor/viaje_aceptado', extra: viaje);
      } else if (viaje.estado == 'EnCurso') {
        context.go('/conductor/viaje_en_progreso', extra: viaje);
      }
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _tiempoEnLineaTimer?.cancel();
    super.dispose();
  }

  // 📍 Get driver's current location
  Future<void> _obtenerUbicacionConductor() async {
    try {
      final servicioHabilitado = await Geolocator.isLocationServiceEnabled();
      if (!servicioHabilitado) {
        setState(() => _cargandoUbicacion = false);
        return;
      }

      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
        if (permiso == LocationPermission.denied) {
          setState(() {
            _cargandoUbicacion = false;
            _permisosDenegados = true;
            _mostrarDialogoPermisos = true;
          });
          return;
        }
      }
      if (permiso == LocationPermission.deniedForever) {
        setState(() {
          _cargandoUbicacion = false;
          _permisosDenegados = true;
          _mostrarDialogoPermisos = true;
        });
        return;
      }

      // Reset denied state if we have permission
      setState(() {
        _permisosDenegados = false;
        _mostrarDialogoPermisos = false;
      });

      final posicion = await Geolocator.getCurrentPosition();
      setState(() {
        _posicionConductor = LatLng(posicion.latitude, posicion.longitude);
        _cargandoUbicacion = false;
        _actualizarMarcadores();
      });

      final controller = await _mapController.future;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(_posicionConductor, 15),
      );
    } catch (e) {
      setState(() => _cargandoUbicacion = false);
    }
  }

  void _actualizarMarcadores() {
    _markers.clear();

    // Add driver's location marker
    _markers.add(
      Marker(
        markerId: const MarkerId('conductor'),
        position: _posicionConductor,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(title: 'Tu ubicación'),
      ),
    );

    // Add pending trips markers
    for (var viaje in _viajesPendientes) {
      _markers.add(
        Marker(
          markerId: MarkerId('origen_${viaje.idViaje}'),
          position: LatLng(viaje.origenLat, viaje.origenLng),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: const InfoWindow(title: 'Punto de recogida'),
        ),
      );
    }
  }

  Future<void> _cargarViajesPendientes() async {
    if (!_estaOnline) return;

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
          _actualizarMarcadores();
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
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_estaOnline && mounted) {
        _cargarViajesPendientes();
        _cargarEstadisticasHoy(); // Actualizar estadísticas en tiempo real
      }
    });
  }

  void _iniciarContadorTiempoEnLinea() {
    _tiempoEnLineaTimer?.cancel();
    _tiempoEnLineaTimer = Timer.periodic(const Duration(minutes: 1), (timer) async {
      if (_estaOnline && mounted) {
        setState(() => _tiempoEnLineaMin++);
        await _guardarTiempoEnLinea(); // Guardar cada minuto
      }
    });
  }

  void _detenerPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<void> _toggleOnline() async {
    if (!_estaOnline) {
      // Verificar requisitos antes de ponerse en línea
      final requisitosOk = await ServicioVerificacion.verificarRequisitos(
        context,
      );
      if (!requisitosOk) return;
    }

    setState(() => _estaOnline = !_estaOnline);
    if (_estaOnline) {
      _cargarViajesPendientes();
      _cargarEstadisticasHoy(); // Actualizar estadísticas al ponerse en línea
      _iniciarPolling();
      _iniciarContadorTiempoEnLinea();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🟢 Ahora estás en línea y puedes recibir viajes'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      _detenerPolling();
      _tiempoEnLineaTimer?.cancel();
      setState(() {
        _viajesPendientes = [];
        _actualizarMarcadores();
      });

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

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const Center(child: CircularProgressIndicator(color: Colors.white)),
    );

    final resultado = await ApiConductor.aceptarViaje(viaje.idViaje!);

    if (mounted) Navigator.pop(context);

    if (resultado['exito'] == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Viaje aceptado exitosamente'),
          backgroundColor: Colors.green,
        ),
      );
      context.push('/conductor/viaje_aceptado', extra: viaje);
      _cargarViajesPendientes();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resultado['mensaje'] ?? 'Error al aceptar viaje'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(usuarioProveedor);

    return Scaffold(
      key: _scaffoldKey,
      drawer: const MenuLateralConductorWidget(),
      backgroundColor: Colors.grey.shade100,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // ============================================
                // 📱 HEADER: Status & Stats
                // ============================================
                _buildHeader(),

                // ⚠️ Small persistent warning banner
                if (_permisosDenegados)
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade600,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_off_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Activa la ubicación para recibir viajes',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () async {
                            await Geolocator.openAppSettings();
                            _obtenerUbicacionConductor();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Activar',
                              style: TextStyle(
                                color: Colors.orange.shade600,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // ============================================
                // 🗺️ MAP SECTION
                // ============================================
                Expanded(flex: 2, child: _buildMapSection()),

                // ============================================
                // 📋 AVAILABLE TRIPS SECTION
                // ============================================
                Expanded(flex: 3, child: _buildTripsSection()),
              ],
            ),

            // ============================================
            // ⚠️ PERMISSION WARNING DIALOG
            // ============================================
            if (_mostrarDialogoPermisos)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.5),
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_off_rounded,
                            size: 48,
                            color: Colors.green,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Ubicación necesaria',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Para recibir solicitudes de viajes, necesitamos acceder a tu ubicación. Por favor activa los permisos en la configuración.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () async {
                                await Geolocator.openAppSettings();
                                _obtenerUbicacionConductor();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Ir a Configuración',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () {
                              setState(() => _mostrarDialogoPermisos = false);
                            },
                            child: const Text(
                              'Cancelar',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // 📱 HEADER WIDGET
  // ============================================
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _estaOnline
              ? [Colors.green.shade700, Colors.green.shade500]
              : [Colors.grey.shade700, Colors.grey.shade500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top row: Status toggle & Logout
          Row(
            children: [
              // Online/Offline status
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _estaOnline
                            ? Colors.white
                            : Colors.grey.shade300,
                        boxShadow: _estaOnline
                            ? [
                                BoxShadow(
                                  color: Colors.white.withOpacity(0.6),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ]
                            : [],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _estaOnline ? 'EN LÍNEA' : 'FUERA DE LÍNEA',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(
                      value: _estaOnline,
                      onChanged: (value) => _toggleOnline(),
                      activeColor: Colors.white,
                      activeTrackColor: Colors.green.shade300,
                      inactiveThumbColor: Colors.grey.shade400,
                      inactiveTrackColor: Colors.grey.shade600,
                    ),
                  ],
                ),
              ),
              // Menu button
              IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                tooltip: 'Menú',
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Statistics cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.local_taxi,
                  label: 'Viajes hoy',
                  value: '$_viajesCompletadosHoy',
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.attach_money,
                  label: 'Ganancias',
                  value: 'C\$ ${_gananciasHoy.toStringAsFixed(0)}',
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.access_time,
                  label: 'En línea',
                  value: '${_tiempoEnLineaMin} min',
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 10, color: color.withOpacity(0.9)),
          ),
        ],
      ),
    );
  }

  // ============================================
  // 🗺️ MAP WIDGET
  // ============================================
  Widget _buildMapSection() {
    if (_cargandoUbicacion) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: GoogleMap(
          onMapCreated: (controller) => _mapController.complete(controller),
          initialCameraPosition: CameraPosition(
            target: _posicionConductor,
            zoom: 15,
          ),
          markers: _markers,
          myLocationEnabled: true,
          myLocationButtonEnabled: true,
          zoomControlsEnabled: false,
          compassEnabled: true,
          mapType: MapType.normal,
        ),
      ),
    );
  }

  // ============================================
  // 📋 TRIPS LIST WIDGET
  // ============================================
  Widget _buildTripsSection() {
    if (!_estaOnline) {
      return _buildOfflineMessage();
    }

    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_viajesPendientes.isEmpty) {
      return _buildNoTripsMessage();
    }

    return Column(
      children: [
        // Section header
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.list_alt, color: Colors.redAccent),
              const SizedBox(width: 8),
              Text(
                'Viajes Disponibles (${_viajesPendientes.length})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),

        // Trips list
        Expanded(
          child: RefreshIndicator(
            onRefresh: _cargarViajesPendientes,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _viajesPendientes.length,
              itemBuilder: (context, index) {
                final viaje = _viajesPendientes[index];
                return _buildTripCard(viaje);
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<String> _getAddress(double lat, double lng) async {
    try {
      final url =
          'https://maps.googleapis.com/maps/api/geocode/json?latlng=$lat,$lng&key=${AppConfig.googleMapsApiKey}';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'] != null && data['results'].isNotEmpty) {
          return data['results'][0]['formatted_address'] ?? '$lat, $lng';
        }
      }
    } catch (e) {
      debugPrint('Error getting address: $e');
    }
    return '$lat, $lng';
  }

  Widget _buildTripCard(Viaje viaje) {
    // Calculate distance from driver to pickup
    final distanciaAlOrigen =
        Geolocator.distanceBetween(
          _posicionConductor.latitude,
          _posicionConductor.longitude,
          viaje.origenLat,
          viaje.origenLng,
        ) /
        1000; // Convert to km

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Distance badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green.shade400, Colors.green.shade600],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.near_me, color: Colors.white, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${distanciaAlOrigen.toStringAsFixed(1)} km de ti',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                // Earnings badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'C\$',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${viaje.costo.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 👤 Información del pasajero
            if (viaje.nombrePasajero != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    // Avatar del pasajero
                    viaje.fotoPasajero != null && viaje.fotoPasajero!.isNotEmpty
                        ? Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.blue, width: 2),
                              image: DecorationImage(
                                image: NetworkImage(viaje.fotoPasajero!),
                                fit: BoxFit.cover,
                              ),
                            ),
                          )
                        : Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.blue, width: 2),
                            ),
                            child: const Icon(Icons.person, color: Colors.blue, size: 24),
                          ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pasajero',
                            style: TextStyle(fontSize: 11, color: Colors.black54),
                          ),
                          Text(
                            viaje.nombrePasajero ?? 'Sin nombre',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Origin
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.location_on,
                    color: Colors.green,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recogida',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      FutureBuilder<String>(
                        future: _getAddress(viaje.origenLat, viaje.origenLng),
                        builder: (context, snapshot) {
                          final address =
                              snapshot.data ?? 'Cargando dirección...';
                          return Text(
                            address,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Destination
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.flag, color: Colors.red, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Destino',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      FutureBuilder<String>(
                        future: _getAddress(viaje.destinoLat, viaje.destinoLng),
                        builder: (context, snapshot) {
                          final address =
                              snapshot.data ?? 'Cargando dirección...';
                          return Text(
                            address,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Trip info row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildTripInfo(
                  Icons.straighten,
                  '${viaje.distanciaKm.toStringAsFixed(1)} km',
                  Colors.blue,
                ),
                _buildTripInfo(
                  Icons.access_time,
                  '${viaje.duracionMin} min',
                  Colors.orange,
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Accept button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _aceptarViaje(viaje),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: const Text(
                  'Aceptar Viaje',
                  style: TextStyle(
                    fontSize: 16,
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

  Widget _buildTripInfo(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildOfflineMessage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.offline_bolt,
              size: 64,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Estás fuera de línea',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Activa el interruptor de arriba\npara comenzar a recibir viajes',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildNoTripsMessage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.directions_car,
              size: 64,
              color: Colors.green.shade400,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Buscando viajes...',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Los viajes disponibles aparecerán aquí',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          const CircularProgressIndicator(color: Colors.green),
        ],
      ),
    );
  }
}
