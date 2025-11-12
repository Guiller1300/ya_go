import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../proveedores/estado_viaje_proveedor.dart';

class SeleccionarPuntoMapaPantalla extends StatefulWidget {
  final double? latInicial;
  final double? lngInicial;
  final String? direccionInicial;

  const SeleccionarPuntoMapaPantalla({
    super.key,
    this.latInicial,
    this.lngInicial,
    this.direccionInicial,
  });

  @override
  State<SeleccionarPuntoMapaPantalla> createState() =>
      _SeleccionarPuntoMapaPantallaState();
}

class _SeleccionarPuntoMapaPantallaState
    extends State<SeleccionarPuntoMapaPantalla>
    with SingleTickerProviderStateMixin {
  final Completer<GoogleMapController> _mapController = Completer();
  LatLng _posicionInicial = const LatLng(12.136389, -86.251389);
  LatLng? _puntoSeleccionado;
  bool _cargandoUbicacion = true;
  String _direccionActual = "Mové el mapa para elegir un punto";

  Timer? _debounce;
  double _zoomActual = 16;

  late AnimationController _animController;
  late Animation<double> _animSalto;

  @override
  void initState() {
    super.initState();

    // 🎞️ Configuración de animación del marcador
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _animSalto = Tween<double>(
      begin: 0,
      end: -12,
    ).chain(CurveTween(curve: Curves.easeInOut)).animate(_animController);

    // ✅ Si vienen coordenadas desde la pantalla anterior
    if (widget.latInicial != null && widget.lngInicial != null) {
      _posicionInicial = LatLng(widget.latInicial!, widget.lngInicial!);
      _puntoSeleccionado = _posicionInicial;
      _direccionActual = widget.direccionInicial ?? 'Punto seleccionado';
      _cargandoUbicacion = false;
    } else {
      _obtenerUbicacion();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // 📍 Obtener ubicación actual si no viene desde inicio
  Future<void> _obtenerUbicacion() async {
    bool servicioHabilitado = await Geolocator.isLocationServiceEnabled();
    if (!servicioHabilitado) return;

    LocationPermission permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
      if (permiso == LocationPermission.denied) return;
    }

    if (permiso == LocationPermission.deniedForever) return;

    final posicion = await Geolocator.getCurrentPosition();
    setState(() {
      _posicionInicial = LatLng(posicion.latitude, posicion.longitude);
      _puntoSeleccionado = _posicionInicial;
      _cargandoUbicacion = false;
    });

    final controller = await _mapController.future;
    controller.animateCamera(CameraUpdate.newLatLngZoom(_posicionInicial, 17));
    _actualizarDireccion(_posicionInicial);
  }

  // 🏷️ Convertir coordenadas a dirección
  Future<void> _actualizarDireccion(LatLng pos) async {
    try {
      final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (marks.isNotEmpty) {
        final p = marks.first;
        final partes = [
          if ((p.street ?? '').isNotEmpty) p.street,
          if ((p.subLocality ?? '').isNotEmpty) p.subLocality,
          if ((p.locality ?? '').isNotEmpty) p.locality,
        ];
        setState(() => _direccionActual = partes.join(', '));
      }
    } catch (_) {
      setState(() => _direccionActual = "No se pudo obtener la dirección");
    }
  }

  // 🔁 Centrar en mi ubicación
  Future<void> _centrarEnMiUbicacion() async {
    final posicion = await Geolocator.getCurrentPosition();
    final controller = await _mapController.future;
    final nuevaPos = LatLng(posicion.latitude, posicion.longitude);
    controller.animateCamera(CameraUpdate.newLatLngZoom(nuevaPos, 17));
    setState(() {
      _puntoSeleccionado = nuevaPos;
    });
    _actualizarDireccion(nuevaPos);
  }

  // 🧭 Orientar el mapa al norte
  Future<void> _orientarAlNorte() async {
    final controller = await _mapController.future;
    final center = _puntoSeleccionado ?? _posicionInicial;
    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: center,
          zoom: _zoomActual.clamp(15, 19),
          bearing: 0,
          tilt: 0,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        alignment: Alignment.center,
        children: [
          _cargandoUbicacion
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.redAccent),
                )
              : GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _posicionInicial,
                    zoom: 16,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  compassEnabled: false,
                  onMapCreated: (controller) =>
                      _mapController.complete(controller),
                  onCameraMove: (pos) {
                    _puntoSeleccionado = pos.target;
                    _zoomActual = pos.zoom;
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 350), () {
                      if (_puntoSeleccionado != null && _zoomActual >= 15) {
                        _actualizarDireccion(_puntoSeleccionado!);
                      }
                    });
                  },
                ),

          AnimatedBuilder(
            animation: _animSalto,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, _animSalto.value - 30),
                child: child,
              );
            },
            child: const Icon(
              Icons.location_on_rounded,
              color: Colors.redAccent,
              size: 60,
              shadows: [
                Shadow(
                  color: Colors.black26,
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
          ),

          // 🔙 Botón volver
          Positioned(
            top: 45,
            left: 16,
            child: SafeArea(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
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
                  padding: const EdgeInsets.all(8),
                  child: const Icon(Icons.arrow_back, color: Colors.black87),
                ),
              ),
            ),
          ),

          // 📍 Dirección actual
          Positioned(
            top: 140,
            left: 25,
            right: 25,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                _direccionActual,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),

          // 📍 Botón centrar ubicación
          Positioned(
            bottom: 140,
            right: 16,
            child: _botonCircular(Icons.my_location, _centrarEnMiUbicacion),
          ),

          // 🧭 Botón orientar al norte
          Positioned(
            bottom: 90,
            right: 16,
            child: _botonCircular(Icons.explore, _orientarAlNorte),
          ),

          // 🚕 Botón confirmar viaje
          Positioned(
            bottom: 35,
            left: 110,
            right: 110,
            child: Consumer(builder: (context, ref, _) {
              final esperando = ref.watch(estadoViajeProvider).esperando;
              return GestureDetector(
                onTap: esperando
                    ? null
                    : () async {
                        if (_puntoSeleccionado == null) return;
                        final posicionActual = await Geolocator.getCurrentPosition();
                        if (context.mounted) {
                          context.push(
                            '/resumen_viaje',
                            extra: {
                              'origenLat': posicionActual.latitude,
                              'origenLng': posicionActual.longitude,
                              'destinoLat': _puntoSeleccionado!.latitude,
                              'destinoLng': _puntoSeleccionado!.longitude,
                              'direccionDestino': _direccionActual,
                            },
                          );
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    gradient: esperando
                        ? const LinearGradient(
                            colors: [Colors.grey, Colors.grey],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          )
                        : const LinearGradient(
                            colors: [Color(0xFFFF6C6C), Color(0xFFE91E63)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.redAccent.withOpacity(0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle, color: Colors.white, size: 20),
                      const SizedBox(width: 6),
                      Text(
                        esperando ? 'Esperando conductor…' : 'Confirmar viaje',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // 🎯 Botón circular reutilizable
  Widget _botonCircular(IconData icono, VoidCallback accion) => GestureDetector(
    onTap: accion,
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(icono, color: Colors.redAccent),
    ),
  );
}
