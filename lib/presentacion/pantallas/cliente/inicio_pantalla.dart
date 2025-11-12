import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'busqueda_destino_pantalla.dart';
import '../../../proveedores/estado_viaje_proveedor.dart';
import '../../widgets/menu_lateral_widget.dart';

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

  late AnimationController _animacionMenu;
  late Animation<double> _rotacionIcono;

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
    _obtenerUbicacion();
  }

  @override
  void dispose() {
    _animacionMenu.dispose();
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
        setState(() => _cargandoUbicacion = false);
        return;
      }
    }
    if (permiso == LocationPermission.deniedForever) {
      setState(() => _cargandoUbicacion = false);
      return;
    }

    final posicion = await Geolocator.getCurrentPosition();
    setState(() {
      _posicionInicial = LatLng(posicion.latitude, posicion.longitude);
      _cargandoUbicacion = false;
    });

    final controller = await _mapController.future;
    await controller.animateCamera(
      CameraUpdate.newLatLngZoom(_posicionInicial, 16),
    );
    _obtenerDireccionDesdeLatLng(_posicionInicial);
  }

  // 🔁 Recentrar en mi ubicación
  Future<void> _centrarEnMiUbicacion() async {
    final posicion = await Geolocator.getCurrentPosition();
    final controller = await _mapController.future;
    final nueva = LatLng(posicion.latitude, posicion.longitude);
    await controller.animateCamera(CameraUpdate.newLatLngZoom(nueva, 16));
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

  // 🎯 Ir a una sugerencia
  Future<void> _irA(String texto) async {
    try {
      final resultados = await locationFromAddress(
        "$texto, Managua, Nicaragua",
      );
      if (resultados.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("No se encontró: $texto")));
        return;
      }
      final loc = resultados.first;
      final controller = await _mapController.future;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(loc.latitude, loc.longitude), 16),
      );
      setState(() {
        _direccionSeleccionada = texto;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error ubicando “$texto”")));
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
          _cargandoUbicacion
              ? const Center(child: CircularProgressIndicator())
              : GoogleMap(
                  mapType: MapType.normal,
                  initialCameraPosition: CameraPosition(
                    target: _posicionInicial,
                    zoom: 15,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  compassEnabled: false,
                  onMapCreated: (controller) =>
                      _mapController.complete(controller),
                  onCameraMove: (pos) => _posicionInicial = pos.target,
                  onCameraIdle: () =>
                      _obtenerDireccionDesdeLatLng(_posicionInicial),
                ),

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

          // 🔍 BARRA DE BÚSQUEDA + BOTÓN MENU CON ANIMACIÓN
          // Dentro del Positioned (barra superior)
          Positioned(
            top: 50,
            left: 15,
            right: 15,
            child: Row(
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
                          // 🔴 color cambiado a rojo institucional
                          icon: const Icon(Icons.menu, color: Colors.redAccent),
                          onPressed: () =>
                              _scaffoldKey.currentState?.openDrawer(),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 10),
                // 🔍 Campo búsqueda
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      final resultado = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BusquedaDestinoPantalla(),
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
                        setState(() => _direccionSeleccionada = direccion);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // 🔴 color cambiado a rojo institucional
                          const Icon(Icons.search, color: Colors.redAccent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _direccionSeleccionada ??
                                  '¿A dónde y por cuánto?',
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (_direccionSeleccionada != null)
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _direccionSeleccionada = null),
                              child: const Icon(
                                Icons.close,
                                color: Colors.grey,
                                size: 20,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 📍 FAB: Mi ubicación
          Positioned(
            right: 15,
            bottom: 180,
            child: FloatingActionButton(
              heroTag: 'fab_mi_ubicacion', // único por pantalla
              backgroundColor: Colors.white,
              elevation: 5,
              onPressed: _centrarEnMiUbicacion,
              child: const Icon(Icons.my_location, color: Colors.redAccent),
            ),
          ),
          // 🧭 FAB: Brújula
          Positioned(
            right: 15,
            bottom: 120,
            child: FloatingActionButton(
              heroTag: 'fab_brujula',
              backgroundColor: Colors.white,
              elevation: 5,
              onPressed: _orientarAlNorte,
              child: const Icon(Icons.explore, color: Colors.redAccent),
            ),
          ),
          // 🚕 Botón “Solicitar viaje”
          Positioned(
            bottom: 90,
            left: 100,
            right: 100,
            child: Consumer(builder: (context, ref, _) {
              final esperando = ref.watch(estadoViajeProvider).esperando;
              return ElevatedButton.icon(
                onPressed: esperando
                    ? null
                    : () async {
                        final posicionActual = await Geolocator.getCurrentPosition();
                        context.push(
                          '/resumen_viaje',
                          extra: {
                            'origenLat': posicionActual.latitude,
                            'origenLng': posicionActual.longitude,
                            'destinoLat': _posicionInicial.latitude,
                            'destinoLng': _posicionInicial.longitude,
                          },
                        );
                      },
                icon: const Icon(Icons.local_taxi, color: Colors.white, size: 18),
                label: Text(
                  esperando ? 'Esperando conductor…' : 'Solicitar viaje',
                  style: const TextStyle(
                    fontSize: 15,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: esperando ? Colors.grey : Colors.redAccent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 4,
                ),
              );
            }),
          ),

          // 💬 Panel sugerencias
          DraggableScrollableSheet(
            initialChildSize: 0.1,
            minChildSize: 0.1,
            maxChildSize: 0.4,
            builder: (context, scrollController) {
              return _panelSugerencias(scrollController);
            },
          ),
        ],
      ),
    );
  }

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

  Widget _panelSugerencias(ScrollController controller) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      boxShadow: [
        BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, -2)),
      ],
    ),
    child: ListView(
      controller: controller,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      children: [
        Center(
          child: Container(
            width: 50,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.explore, color: Colors.redAccent, size: 20),
            SizedBox(width: 8),
            Text(
              'Lugares sugeridos cerca de ti',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Divider(color: Colors.grey[300]),
        _itemSugerencia('Mercado Roberto Huembes'),
        _itemSugerencia('UCA'),
        _itemSugerencia('Universidad Nacional de Ingeniería (UNI)'),
        _itemSugerencia('Multicentro Las Américas'),
      ],
    ),
  );

  /// Crea un ListTile con un icono de lugar y el texto pasado
  /// por par metro. Al presionar el item, se llama a _irA con
  /// el texto como par metro.
  ///
  /// [texto]: El texto que se mostrar en el ListTile.
  Widget _itemSugerencia(String texto) => ListTile(
    leading: const Icon(Icons.place, color: Colors.redAccent),
    title: Text(
      texto,
      style: const TextStyle(color: Colors.black87, fontSize: 15),
    ),
    onTap: () => _irA(texto),
  );
}
