import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'busqueda_destino_pantalla.dart';
import '../../../proveedores/estado_viaje_proveedor.dart';
import '../../widgets/menu_lateral_widget.dart';
import '../../../configuracion/app_config.dart';
import '../../../servicios/servicio_verificacion.dart';

class InicioPantalla extends StatefulWidget {
  const InicioPantalla({super.key});

  @override
  State<InicioPantalla> createState() => _InicioPantallaState();
}

class _InicioPantallaState extends State<InicioPantalla>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final Completer<GoogleMapController> _mapController = Completer();
  LatLng _posicionInicial = const LatLng(12.136389, -86.251389);
  bool _cargandoUbicacion = true;
  bool _buscandoDireccion = false;
  String? _direccionActual;
  String? _direccionSeleccionada;
  bool _permisosDenegados = false; // 🆕 Track permission status
  bool _mostrarDialogoPermisos = false; // 🆕 Control large dialog

  late AnimationController _animacionMenu;
  late Animation<double> _rotacionIcono;

  // 🆕 UX State: track pickup and destination selection
  bool _pickupSelected = false;
  bool _destinationSelected = false;
  String _pickupLabel = 'Usar mi ubicación actual';
  String _destinationLabel = 'Escribe una dirección o lugar';

  // 🆕 Track user's actual location vs map center
  LatLng? _ubicacionUsuario; // Real user location
  bool _mapMovedByUser = false; // Track if user moved the map

  // 💰 Price and time estimation
  double _distanciaKm = 0.0;
  int _tiempoEstimadoMin = 0;
  int _costoEstimado = 0;
  int _costoEstimadoMax = 0;

  // 🚗 Simulated caponeras markers
  final Set<Marker> _caponerasMarkers = {};
  Timer? _caponerasAnimationTimer;
  final List<LatLng> _caponerasPositions = [];
  final List<List<LatLng>> _caponerasRutas = []; // Ruta que sigue cada caponera
  final List<int> _caponerasIndiceRuta = []; // Índice actual en la ruta
  final List<double> _caponerasProgress =
      []; // Progress from 0 to 1 between current and next point
  final List<bool> _caponerasMoviendose = []; // true => animada
  final Set<int> _caponerasRutasEnProgreso =
      {}; // Evita rutas duplicadas en paralelo
  BitmapDescriptor? _caponeraIcon; // Custom icon for caponeras

  // 🎯 Performance optimization: pause animation when user is interacting
  bool _userInteractingWithMap = false;
  int _updateCounter = 0; // Throttle updates

  @override
  void initState() {
    super.initState();
    _animacionMenu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _rotacionIcono = Tween<double>(
      begin: 0,
      end: 0.5,
    ).animate(CurvedAnimation(parent: _animacionMenu, curve: Curves.easeInOut));
    _cargarIconoCaponera();
    _obtenerUbicacion();
  }

  // 🚗 Load custom caponera icon
  Future<void> _cargarIconoCaponera() async {
    _caponeraIcon = await BitmapDescriptor.asset(
      const ImageConfiguration(size: Size(48, 48)),
      'assets/icons/mototaxi.png',
    );
    if (_caponerasPositions.isNotEmpty) {
      _actualizarMarcadoresCaponeras();
    }
  }

  @override
  void dispose() {
    _animacionMenu.dispose();
    _caponerasAnimationTimer?.cancel();
    super.dispose();
  }

  // 📍 Obtener ubicación actual
  Future<void> _obtenerUbicacion() async {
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
          _mostrarDialogoPermisos = true; // Show large dialog initially
        });
        return;
      }
    }
    if (permiso == LocationPermission.deniedForever) {
      setState(() {
        _cargandoUbicacion = false;
        _permisosDenegados = true;
        _mostrarDialogoPermisos = true; // Show large dialog initially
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
      _posicionInicial = LatLng(posicion.latitude, posicion.longitude);
      _ubicacionUsuario = LatLng(
        posicion.latitude,
        posicion.longitude,
      ); // Save real user location
      _cargandoUbicacion = false;
      _pickupSelected = true; // Auto-select pickup on location load
    });

    final controller = await _mapController.future;
    await controller.animateCamera(
      CameraUpdate.newLatLngZoom(_posicionInicial, 16),
    );
    _obtenerDireccionDesdeLatLng(_posicionInicial);

    // 🚗 Generate random caponeras around user
    _generarCaponerasAleatorias(_posicionInicial);
  }

  // 🔁 Recentrar en mi ubicación
  Future<void> _centrarEnMiUbicacion() async {
    final posicion = await Geolocator.getCurrentPosition();
    final controller = await _mapController.future;
    final nueva = LatLng(posicion.latitude, posicion.longitude);
    await controller.animateCamera(CameraUpdate.newLatLngZoom(nueva, 16));
    setState(() {
      _ubicacionUsuario = nueva;
      _posicionInicial = nueva;
      _pickupSelected = true;
      _pickupLabel = 'Mi ubicación actual';
      _mapMovedByUser = false;
      _destinationSelected = false;
      _destinationLabel = 'Escribe una dirección o lugar';
    });
    _obtenerDireccionDesdeLatLng(nueva);
  }

  // 🧭 Volver orientación a norte (bearing=0)
  Future<void> _orientarAlNorte() async {
    final controller = await _mapController.future;
    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: _posicionInicial, zoom: 16, tilt: 0, bearing: 0),
      ),
    );
  }

  // 🏷️ Dirección desde coordenadas
  Future<void> _obtenerDireccionDesdeLatLng(LatLng pos) async {
    setState(() => _buscandoDireccion = true);
    try {
      final lugares = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      final l = lugares.first;
      setState(() {
        _direccionActual =
            "${l.street ?? ''}, ${l.subLocality ?? ''}, ${l.locality ?? ''}";
        _buscandoDireccion = false;
      });
    } catch (_) {
      setState(() {
        _direccionActual = "Ubicación desconocida";
        _buscandoDireccion = false;
      });
    }
  }

  // 📏 Calculate distance between two coordinates (in meters)
  double _calcularDistancia(LatLng from, LatLng to) {
    return Geolocator.distanceBetween(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    );
  }

  // 💰 Calculate price and time estimation based on distance
  void _calcularPrecioYTiempo() {
    if (_ubicacionUsuario == null || !_destinationSelected) {
      setState(() {
        _distanciaKm = 0.0;
        _tiempoEstimadoMin = 0;
        _costoEstimado = 0;
        _costoEstimadoMax = 0;
      });
      return;
    }

    // Calculate distance in km
    final distanciaMetros = _calcularDistancia(
      _ubicacionUsuario!,
      _posicionInicial,
    );
    _distanciaKm = distanciaMetros / 1000;

    // Calculate time (assuming 25 km/h average speed)
    final tiempoMin = (_distanciaKm / 25 * 60).clamp(1, 120);
    _tiempoEstimadoMin = tiempoMin.round();

    // Calculate cost (same formula as resumen_viaje_pantalla)
    const double costoBase = 30; // tarifa mínima
    const double costoPorKm = 15; // tarifa variable
    final double costoFinal = costoBase + (_distanciaKm * costoPorKm);

    // Round to nearest multiple of 5
    final int costoRedondeado = (costoFinal / 5).round() * 5;

    // Create a range (±10 córdobas)
    setState(() {
      _costoEstimado = (costoRedondeado - 10).clamp(30, 1000);
      _costoEstimadoMax = (costoRedondeado + 10).clamp(30, 1000);
    });
  }

  // 🚗 Generate random caponera positions around user location
  Future<void> _generarCaponerasAleatorias(LatLng centro) async {
    final random = Random();
    _caponerasPositions.clear();
    _caponerasRutas.clear();
    _caponerasIndiceRuta.clear();
    _caponerasProgress.clear();
    _caponerasMoviendose.clear();
    _caponerasRutasEnProgreso.clear();

    // Generate random number of caponeras between 10 and 20
    final numCaponeras = 10 + random.nextInt(11); // 10 to 20 inclusive
    debugPrint('🚗 Generando $numCaponeras caponeras...');

    for (int i = 0; i < numCaponeras; i++) {
      // Random distance: 500m - 1500m from center (longer distances = main roads)
      final distanceMeters = 500 + random.nextDouble() * 1000;
      final angle = random.nextDouble() * 2 * pi;

      final latOffset = (distanceMeters / 111000) * cos(angle);
      final lngOffset =
          (distanceMeters / (111000 * cos(centro.latitude * pi / 180))) *
          sin(angle);

      final puntoInicio = LatLng(
        centro.latitude + latOffset,
        centro.longitude + lngOffset,
      );

      // Generate a random destination for this caponera (longer routes)
      final distanceDestino = 800 + random.nextDouble() * 1200;
      final angleDestino = random.nextDouble() * 2 * pi;

      final latOffsetDest = (distanceDestino / 111000) * cos(angleDestino);
      final lngOffsetDest =
          (distanceDestino / (111000 * cos(centro.latitude * pi / 180))) *
          sin(angleDestino);

      final puntoDestino = LatLng(
        centro.latitude + latOffsetDest,
        centro.longitude + lngOffsetDest,
      );

      // Get route from Google Directions API
      final ruta = await _obtenerRutaEntrePuntos(puntoInicio, puntoDestino);

      if (ruta.isNotEmpty) {
        _caponerasPositions.add(ruta.first);
        _caponerasRutas.add(ruta);
        _caponerasIndiceRuta.add(0);
        _caponerasProgress.add(0.0);

        // 60% chance of being in motion, 40% chance of being static
        final estaEnMovimiento = random.nextDouble() < 0.6;
        _caponerasMoviendose.add(estaEnMovimiento);
      }
    }

    // Ensure at least 30% of caponeras are moving
    final caponerasMoviendoseCount = _caponerasMoviendose
        .where((m) => m)
        .length;
    final minMoviendose = (numCaponeras * 0.3).ceil();

    if (caponerasMoviendoseCount < minMoviendose) {
      // Activate more caponeras to reach minimum threshold
      final cuantasActivar = minMoviendose - caponerasMoviendoseCount;
      final estaticasIndices = <int>[];

      for (int i = 0; i < _caponerasMoviendose.length; i++) {
        if (!_caponerasMoviendose[i]) {
          estaticasIndices.add(i);
        }
      }

      estaticasIndices.shuffle(random);
      for (int i = 0; i < cuantasActivar && i < estaticasIndices.length; i++) {
        _caponerasMoviendose[estaticasIndices[i]] = true;
      }
    }

    final moviendo = _caponerasMoviendose.where((m) => m).length;
    final estaticas = _caponerasMoviendose.length - moviendo;
    debugPrint('🚗 Caponeras: $moviendo en movimiento, $estaticas estáticas');

    if (mounted) {
      setState(() {});
      _actualizarMarcadoresCaponeras();
      _iniciarAnimacionCaponeras();
    }
  }

  // 🚗 Get route between two points using Google Directions API
  Future<List<LatLng>> _obtenerRutaEntrePuntos(
    LatLng origen,
    LatLng destino,
  ) async {
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=${origen.latitude},${origen.longitude}&'
        'destination=${destino.latitude},${destino.longitude}&'
        'mode=driving&'
        'avoid=tolls&'
        'alternatives=false&'
        'key=${AppConfig.googleMapsApiKey}',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final polylinePoints = route['overview_polyline']['points'];

          // Decode the polyline to get actual road points
          final List<LatLng> puntos = _decodePolyline(polylinePoints);

          // Interpolate more points between each consecutive pair for smoother movement
          final List<LatLng> puntosInterpolados = [];
          for (int i = 0; i < puntos.length - 1; i++) {
            final interpolated = _interpolarPuntos(
              puntos[i],
              puntos[i + 1],
              5,
            ); // 5 points between each pair for smooth movement
            puntosInterpolados.addAll(interpolated);
            if (i < puntos.length - 2) {
              // Remove duplicate end point except for the last one
              puntosInterpolados.removeLast();
            }
          }

          // Make route loop by adding reverse path (back to start)
          final List<LatLng> reversePath = [];
          for (int i = puntosInterpolados.length - 1; i > 0; i--) {
            reversePath.add(puntosInterpolados[i]);
          }
          puntosInterpolados.addAll(reversePath);

          return puntosInterpolados;
        }
      }
    } catch (e) {
      debugPrint('Error obteniendo ruta: $e');
    }

    // Fallback: return simple straight line with interpolation (make it a loop)
    final straightLine = _interpolarPuntos(origen, destino, 20);
    final reverseLine = straightLine.reversed.toList();
    // Remove duplicate at connection point
    reverseLine.removeAt(0);
    return straightLine + reverseLine;
  }

  // 🚗 Decode polyline from Google Directions API
  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }

    return points;
  }

  // 🚗 Interpolate points between two locations
  List<LatLng> _interpolarPuntos(LatLng inicio, LatLng fin, int numPuntos) {
    final List<LatLng> puntos = [];
    for (int i = 0; i <= numPuntos; i++) {
      final t = i / numPuntos;
      final lat = inicio.latitude + (fin.latitude - inicio.latitude) * t;
      final lng = inicio.longitude + (fin.longitude - inicio.longitude) * t;
      puntos.add(LatLng(lat, lng));
    }
    return puntos;
  }

  // 🚗 Update caponera markers on map
  void _actualizarMarcadoresCaponeras() {
    // Only update if user is not interacting with the map
    if (_userInteractingWithMap) return;

    // Throttle updates: only update every 3rd call (reduces frequency from 20fps to ~6fps)
    _updateCounter++;
    if (_updateCounter % 3 != 0) return;

    _caponerasMarkers.clear();
    for (int i = 0; i < _caponerasPositions.length; i++) {
      _caponerasMarkers.add(
        Marker(
          markerId: MarkerId('caponera_$i'),
          position: _caponerasPositions[i],
          icon:
              _caponeraIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
          anchor: const Offset(0.5, 0.5),
        ),
      );
    }

    // Use setState with minimal rebuild
    if (mounted) {
      setState(() {});
    }
  }

  // 🚗 Start animation timer for caponeras
  void _iniciarAnimacionCaponeras() {
    _caponerasAnimationTimer?.cancel();

    // Reduced frequency: Update positions every 150ms instead of 50ms (10fps instead of 20fps)
    // This significantly reduces CPU usage while keeping smooth appearance
    _caponerasAnimationTimer = Timer.periodic(
      const Duration(milliseconds: 150),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        // Skip updates if user is interacting with the map
        if (_userInteractingWithMap) return;

        // Move each caponera smoothly along their route
        for (int i = 0; i < _caponerasPositions.length; i++) {
          if (i >= _caponerasRutas.length ||
              i >= _caponerasProgress.length ||
              i >= _caponerasMoviendose.length ||
              !_caponerasMoviendose[i]) {
            continue;
          }

          final ruta = _caponerasRutas[i];
          if (ruta.isEmpty) continue;

          final indiceActual = _caponerasIndiceRuta[i];

          // Check if we reached the end of the route
          if (indiceActual + 1 >= ruta.length) {
            // Loop back to beginning of route (routes are now loops)
            _caponerasIndiceRuta[i] = 0;
            _caponerasProgress[i] = 0.0;
            // Generate new route in background (async)
            _generarNuevaRutaParaCaponera(i);
            continue;
          }

          // Interpolate between current and next point
          final currentPos = ruta[indiceActual];
          final nextPos = ruta[indiceActual + 1];
          final progress = _caponerasProgress[i];

          final lat =
              currentPos.latitude +
              (nextPos.latitude - currentPos.latitude) * progress;
          final lng =
              currentPos.longitude +
              (nextPos.longitude - currentPos.longitude) * progress;

          _caponerasPositions[i] = LatLng(lat, lng);

          // Compensate for lower frequency by increasing step size
          _caponerasProgress[i] += 0.06; // Adjusted for 150ms interval

          // If progress complete, move to next segment
          if (_caponerasProgress[i] >= 1.0) {
            _caponerasIndiceRuta[i] = indiceActual + 1;
            _caponerasProgress[i] = 0.0;
          }
        }

        _actualizarMarcadoresCaponeras();
      },
    );
  }

  // 🚗 Generate new route for a specific caponera
  Future<void> _generarNuevaRutaParaCaponera(int indice) async {
    if (_ubicacionUsuario == null ||
        indice >= _caponerasPositions.length ||
        _caponerasRutasEnProgreso.contains(indice)) {
      return;
    }

    _caponerasRutasEnProgreso.add(indice);

    final random = Random();
    final centro = _ubicacionUsuario!;

    // Random destination near user (longer distance for main roads)
    final distanceDestino = 800 + random.nextDouble() * 1200;
    final angleDestino = random.nextDouble() * 2 * pi;

    final latOffsetDest = (distanceDestino / 111000) * cos(angleDestino);
    final lngOffsetDest =
        (distanceDestino / (111000 * cos(centro.latitude * pi / 180))) *
        sin(angleDestino);

    final puntoDestino = LatLng(
      centro.latitude + latOffsetDest,
      centro.longitude + lngOffsetDest,
    );

    // Get new route
    try {
      final ruta = await _obtenerRutaEntrePuntos(
        _caponerasPositions[indice],
        puntoDestino,
      );

      if (ruta.isNotEmpty && indice < _caponerasRutas.length) {
        _caponerasRutas[indice] = ruta;
        _caponerasIndiceRuta[indice] = 0;
        _caponerasProgress[indice] = 0.0;

        if (indice < _caponerasPositions.length) {
          _caponerasPositions[indice] = ruta.first;
        }
        // Keep the same moving status - don't randomly change it
        // This way caponeras maintain their behavior (moving or static)
      }
    } finally {
      _caponerasRutasEnProgreso.remove(indice);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: const MenuLateralWidget(),
      onDrawerChanged: (abierto) {
        if (abierto) {
          _animacionMenu.forward();
        } else {
          _animacionMenu.reverse();
        }
      },
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ============================================
          // 🗺️ MAP SECTION
          // ============================================
          _cargandoUbicacion
              ? const Center(child: CircularProgressIndicator())
              : GoogleMap(
                  mapType: MapType.normal,
                  initialCameraPosition: CameraPosition(
                    target: _posicionInicial,
                    zoom: 15,
                  ),
                  markers: _caponerasMarkers,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  compassEnabled: false,
                  onMapCreated: (controller) =>
                      _mapController.complete(controller),
                  onCameraMoveStarted: () {
                    // Pause caponera animations while user moves the map
                    _userInteractingWithMap = true;
                  },
                  onCameraMove: (pos) {
                    // Update position without setState to avoid expensive rebuilds during drag
                    _posicionInicial = pos.target;

                    // If we have user location and map center differs, user moved the map
                    if (_ubicacionUsuario != null) {
                      final distance = _calcularDistancia(
                        _ubicacionUsuario!,
                        pos.target,
                      );
                      if (distance > 50) {
                        // More than 50 meters away
                        _mapMovedByUser = true;
                      }
                    }
                  },
                  onCameraIdle: () async {
                    // Resume caponera animations
                    setState(() {
                      _userInteractingWithMap = false;
                    });

                    await _obtenerDireccionDesdeLatLng(_posicionInicial);
                    // If user moved map, mark this as destination
                    if (_mapMovedByUser && mounted) {
                      setState(() {
                        _destinationSelected = true;
                        _destinationLabel =
                            _direccionActual ?? 'Destino seleccionado';
                      });
                      // Calculate price and time when destination changes
                      _calcularPrecioYTiempo();
                    }
                  },
                ),

          // 📍 Center pin on map
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (_buscandoDireccion)
                  Transform.translate(
                    offset: const Offset(0, -60),
                    child: _buildDireccionCard("Obteniendo dirección..."),
                  )
                else if (_direccionActual != null)
                  Transform.translate(
                    offset: const Offset(0, -60),
                    child: _buildDireccionCard(_direccionActual!),
                  ),
                Transform.translate(
                  offset: const Offset(0, -22.5),
                  child: const Icon(
                    Icons.location_on,
                    color: Colors.redAccent,
                    size: 45,
                  ),
                ),
              ],
            ),
          ),

          // 🏷️ Badge showing nearby caponeras
          if (!_mapMovedByUser &&
              _caponerasPositions
                  .isNotEmpty) // Only show when user hasn't moved the map
            Positioned(
              top: 120,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_taxi,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_caponerasPositions.length} caponeras cerca de vos',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ============================================
          // 📋 HEADER: Menu + Search Card
          // ============================================
          Positioned(
            top: 50,
            left: 15,
            right: 15,
            child: Column(
              children: [
                // Menu button row
                Row(
                  children: [
                    AnimatedBuilder(
                      animation: _rotacionIcono,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _rotacionIcono.value * 3.1416,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.menu,
                                color: Colors.redAccent,
                              ),
                              onPressed: () =>
                                  _scaffoldKey.currentState?.openDrawer(),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 10),
                    // 🆕 Pickup/Destination Card
                    Expanded(child: _buildPickupDestinationCard()),
                  ],
                ),
                // ⚠️ Small persistent warning banner
                if (_permisosDenegados) ...[
                  const SizedBox(height: 10),
                  Container(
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
                            'Activa la ubicación para continuar',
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
                            _obtenerUbicacion();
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
                ],
              ],
            ),
          ),

          // ============================================
          // 🔘 MAP CONTROL BUTTONS (My Location, Compass)
          // ============================================
          Positioned(
            right: 15,
            bottom: 240,
            child: Column(
              children: [
                FloatingActionButton(
                  heroTag: 'fab_mi_ubicacion',
                  backgroundColor: Colors.white,
                  elevation: 5,
                  onPressed: _centrarEnMiUbicacion,
                  mini: true,
                  child: const Icon(Icons.my_location, color: Colors.redAccent),
                ),
                const SizedBox(height: 10),
                FloatingActionButton(
                  heroTag: 'fab_brujula',
                  backgroundColor: Colors.white,
                  elevation: 5,
                  onPressed: _orientarAlNorte,
                  mini: true,
                  child: const Icon(Icons.explore, color: Colors.redAccent),
                ),
              ],
            ),
          ),

          // ============================================
          // 📊 BOTTOM SHEET: Price estimate + Request button
          // ============================================
          Positioned(bottom: 0, left: 0, right: 0, child: _buildBottomSheet()),

          // ============================================
          // ⚠️ PERMISSION WARNING BANNER
          // ============================================
          if (_mostrarDialogoPermisos)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              bottom: 0,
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
                          color: Colors.redAccent,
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
                          'Para pedir una caponera, necesitamos acceder a tu ubicación. Por favor activa los permisos en la configuración.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, color: Colors.black54),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () async {
                              await Geolocator.openAppSettings();
                              // Re-check after returning from settings
                              _obtenerUbicacion();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                              padding: const EdgeInsets.symmetric(vertical: 12),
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
                            // Only close the large dialog, keep small banner visible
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
    );
  }

  // ============================================
  // 🆕 PICKUP & DESTINATION CARD
  // ============================================
  Widget _buildPickupDestinationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Pickup section
          Row(
            children: [
              const Icon(Icons.circle, color: Colors.green, size: 12),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '¿Dónde te recogemos?',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    GestureDetector(
                      onTap: () {
                        _centrarEnMiUbicacion();
                      },
                      child: Text(
                        _pickupLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: Colors.grey.shade300, height: 1),
          const SizedBox(height: 12),
          // Destination section
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.redAccent, size: 12),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '¿A dónde vas?',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    GestureDetector(
                      onTap: () async {
                        // Verificar requisitos antes de buscar destino
                        final requisitosOk =
                            await ServicioVerificacion.verificarRequisitos(
                              context,
                            );
                        if (!requisitosOk) return;

                        final resultado = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const BusquedaDestinoPantalla(),
                          ),
                        );
                        if (resultado != null && resultado is Map) {
                          final lat = resultado['lat'];
                          final lng = resultado['lng'];
                          final direccion = resultado['direccion'];
                          final controller = await _mapController.future;
                          await controller.animateCamera(
                            CameraUpdate.newLatLngZoom(LatLng(lat, lng), 16),
                          );
                          setState(() {
                            _direccionSeleccionada = direccion;
                            _destinationSelected = true;
                            _destinationLabel = direccion;
                          });
                          // Calculate price and time when destination is selected
                          _calcularPrecioYTiempo();
                        }
                      },
                      child: Text(
                        _destinationLabel,
                        style: TextStyle(
                          fontSize: 14,
                          color: _destinationSelected
                              ? Colors.black87
                              : Colors.grey.shade600,
                          fontWeight: _destinationSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================
  // 🆕 BOTTOM SHEET WITH PRICE ESTIMATE
  // ============================================
  Widget _buildBottomSheet() {
    final bool canRequestRide = _pickupSelected && _destinationSelected;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!canRequestRide) ...[
              // Show message when pickup or destination not selected
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.grey.shade600,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Completa origen y destino para ver el precio estimado',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // Show price and time estimate
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Precio estimado',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'C\$ $_costoEstimado – C\$ $_costoEstimadoMax',
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Tiempo estimado',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time,
                            size: 16,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$_tiempoEstimadoMin min',
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Safety row
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200, width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      color: Colors.green,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Conductores verificados · Podés compartir tu viaje',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green.shade900,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            // Request button
            Consumer(
              builder: (context, ref, _) {
                final esperando = ref.watch(estadoViajeProvider).esperando;

                return SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: (canRequestRide && !esperando)
                        ? () async {
                            // Verificar requisitos antes de pedir viaje
                            final requisitosOk =
                                await ServicioVerificacion.verificarRequisitos(
                                  context,
                                );
                            if (!requisitosOk) return;

                            // Log request
                            debugPrint(
                              '🚕 Viaje solicitado: $_pickupLabel -> $_destinationLabel',
                            );

                            final posicionActual =
                                await Geolocator.getCurrentPosition();
                            if (!mounted) return;
                            context.push(
                              '/resumen_viaje',
                              extra: {
                                'origenLat': posicionActual.latitude,
                                'origenLng': posicionActual.longitude,
                                'destinoLat': _posicionInicial.latitude,
                                'destinoLng': _posicionInicial.longitude,
                              },
                            );
                          }
                        : null,
                    icon: const Icon(
                      Icons.local_taxi,
                      color: Colors.white,
                      size: 20,
                    ),
                    label: Text(
                      esperando ? 'Esperando conductor…' : 'Pedir caponera',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: (canRequestRide && !esperando)
                          ? Colors.redAccent
                          : Colors.grey.shade400,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: canRequestRide ? 4 : 0,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // 🏷️ ADDRESS CARD (floating above pin)
  // ============================================
  Widget _buildDireccionCard(String texto) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      boxShadow: [
        BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 5),
      ],
    ),
    child: Text(
      texto,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: Colors.black87,
      ),
    ),
  );
}
