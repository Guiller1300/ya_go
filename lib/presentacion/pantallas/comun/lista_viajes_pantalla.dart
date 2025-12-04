import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geocoding/geocoding.dart';
import '../../../modelos/viaje_model.dart';
import '../../../servicios/api_viajes.dart';
import '../../../servicios/sesion_servicio.dart';
import 'package:go_router/go_router.dart';

import 'package:intl/date_symbol_data_local.dart';

class ListaViajesPantalla extends StatefulWidget {
  const ListaViajesPantalla({super.key});

  @override
  State<ListaViajesPantalla> createState() => _ListaViajesPantallaState();
}

class _ListaViajesPantallaState extends State<ListaViajesPantalla> {
  bool _cargando = true;
  List<Viaje> _viajes = [];
  Map<String, String> _direccionesCache = {};
  String _userRole = 'Cliente';
  // Usar fecha actual en hora de Nicaragua (UTC-6) para coincidir con las fechas del servidor
  DateTime _fechaFiltro = _obtenerFechaServidor();

  /// Obtiene la fecha actual en la zona horaria del servidor (Nicaragua, UTC-6)
  static DateTime _obtenerFechaServidor() {
    // Obtener hora UTC actual
    final utcNow = DateTime.now().toUtc();
    // Restar 6 horas para obtener hora de Nicaragua
    final nicaraguaNow = utcNow.subtract(const Duration(hours: 6));
    // Retornar como DateTime local para evitar conversiones
    return DateTime(
      nicaraguaNow.year,
      nicaraguaNow.month,
      nicaraguaNow.day,
      nicaraguaNow.hour,
      nicaraguaNow.minute,
      nicaraguaNow.second,
    );
  }

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('es');
    _cargarDatos();
  }

  Future<void> _seleccionarFecha() async {
    final fechaServidor = _obtenerFechaServidor();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _fechaFiltro,
      firstDate: DateTime(2024),
      lastDate: fechaServidor,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.redAccent,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _fechaFiltro) {
      setState(() {
        _fechaFiltro = picked;
      });
    }
  }

  List<Viaje> get _viajesFiltrados {
    return _viajes.where((v) {
      if (v.fechaSolicitud == null) return false;
      return v.fechaSolicitud!.year == _fechaFiltro.year &&
          v.fechaSolicitud!.month == _fechaFiltro.month &&
          v.fechaSolicitud!.day == _fechaFiltro.day;
    }).toList();
  }

  Future<void> _cargarDatos() async {
    // Obtener el rol del usuario
    final usuario = await SesionServicio.obtenerUsuario();
    if (usuario != null && usuario.roles.isNotEmpty) {
      setState(() {
        _userRole = usuario.roles.first;
      });
    }

    // Cargar viajes
    await _cargarViajes();
  }

  Future<void> _cargarViajes() async {
    try {
      final viajes = await ApiViajes.obtenerMisViajes();

      // Debug: Imprimir información sobre los viajes cargados
      debugPrint('📋 Total de viajes cargados: ${viajes.length}');
      debugPrint('📅 Fecha filtro actual: $_fechaFiltro');
      for (var viaje in viajes) {
        debugPrint('   - Viaje ${viaje.idViaje}: ${viaje.fechaSolicitud} (${viaje.estado})');
      }

      if (mounted) {
        setState(() {
          _viajes = viajes;
          _cargando = false;
        });

        // Debug: Imprimir viajes filtrados
        debugPrint('🔍 Viajes filtrados para ${_fechaFiltro.year}-${_fechaFiltro.month}-${_fechaFiltro.day}: ${_viajesFiltrados.length}');
      }
    } catch (e) {
      debugPrint('❌ Error al cargar viajes: $e');
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al cargar viajes: $e')));
      }
    }
  }

  Future<String> _obtenerDireccion(double lat, double lng) async {
    final key = '$lat,$lng';

    if (_direccionesCache.containsKey(key)) {
      return _direccionesCache[key]!;
    }

    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final direccion = [
          place.street,
          place.locality,
        ].where((e) => e != null && e.isNotEmpty).join(', ');

        final resultado = direccion.isNotEmpty
            ? direccion
            : 'Lat: ${lat.toStringAsFixed(4)}, Lng: ${lng.toStringAsFixed(4)}';
        _direccionesCache[key] = resultado;
        return resultado;
      }
    } catch (e) {
      debugPrint('Error obteniendo dirección: $e');
    }

    return 'Lat: ${lat.toStringAsFixed(4)}, Lng: ${lng.toStringAsFixed(4)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Mis Viajes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Filtro de fecha
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  color: Colors.grey.shade50,
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: _seleccionarFecha,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: 20,
                                      color: Colors.redAccent,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      DateFormat(
                                        'EEEE, d MMMM yyyy',
                                        'es',
                                      ).format(_fechaFiltro),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Lista de viajes
                Expanded(
                  child: _viajesFiltrados.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _viajesFiltrados.length,
                          itemBuilder: (context, index) {
                            return _buildViajeCard(_viajesFiltrados[index]);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No tienes viajes registrados',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViajeCard(Viaje viaje) {
    final fecha = viaje.fechaSolicitud != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(viaje.fechaSolicitud!)
        : 'Fecha desconocida';

    final esFinalizado = viaje.estado == 'Finalizado';
    final esEnCurso = viaje.estado == 'EnCurso';
    final colorEstado = esFinalizado
        ? const Color(0xFF10B981)
        : esEnCurso
        ? const Color(0xFFF59E0B)
        : const Color(0xFF6366F1);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Colors.grey.shade50],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colorEstado.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            GoRouter.of(context).push('/detalle_viaje', extra: viaje);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 6,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [colorEstado, colorEstado.withOpacity(0.6)],
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                size: 16,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                fecha,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  colorEstado.withOpacity(0.15),
                                  colorEstado.withOpacity(0.08),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colorEstado.withOpacity(0.3),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: colorEstado,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: colorEstado.withOpacity(0.4),
                                        blurRadius: 4,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  viaje.estado ?? 'Desconocido',
                                  style: TextStyle(
                                    color: colorEstado,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.grey.shade200,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            _buildModernLocationRow(
                              Icons.radio_button_checked,
                              const Color(0xFF10B981),
                              'Origen',
                              viaje.origenLat,
                              viaje.origenLng,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                children: [
                                  const SizedBox(width: 11),
                                  Container(
                                    width: 2,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          const Color(
                                            0xFF10B981,
                                          ).withOpacity(0.3),
                                          const Color(
                                            0xFFEF4444,
                                          ).withOpacity(0.3),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _buildModernLocationRow(
                              Icons.location_on,
                              const Color(0xFFEF4444),
                              'Destino',
                              viaje.destinoLat,
                              viaje.destinoLng,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              colorEstado.withOpacity(0.05),
                              colorEstado.withOpacity(0.02),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.payments_rounded,
                                      size: 16,
                                      color: Colors.grey.shade500,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Costo total',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    const Text(
                                      'C\$',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF10B981),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      viaje.costo.toStringAsFixed(0),
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF10B981),
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            if (_shouldShowOtherPerson(viaje))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            colorEstado.withOpacity(0.8),
                                            colorEstado,
                                          ],
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.person_rounded,
                                        color: Colors.white,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _getOtherPersonLabel(),
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey.shade500,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _getOtherPersonName(viaje),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1F2937),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                          ],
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
    );
  }

  Widget _buildModernLocationRow(
    IconData icon,
    Color color,
    String label,
    double lat,
    double lng,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.4), width: 2),
          ),
          child: Icon(icon, size: 12, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 4),
              FutureBuilder<String>(
                future: _obtenerDireccion(lat, lng),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Row(
                      children: [
                        SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.grey.shade400,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Cargando dirección...',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade400,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    );
                  }
                  return Text(
                    snapshot.data ?? 'Dirección no disponible',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1F2937),
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool _shouldShowOtherPerson(Viaje viaje) {
    if (_userRole == 'Conductor') {
      return viaje.nombrePasajero != null;
    } else {
      return viaje.nombreConductor != null;
    }
  }

  String _getOtherPersonLabel() {
    return _userRole == 'Conductor' ? 'Pasajero' : 'Conductor';
  }

  String _getOtherPersonName(Viaje viaje) {
    if (_userRole == 'Conductor') {
      return viaje.nombrePasajero ?? 'Desconocido';
    } else {
      return viaje.nombreConductor ?? 'Desconocido';
    }
  }
}
