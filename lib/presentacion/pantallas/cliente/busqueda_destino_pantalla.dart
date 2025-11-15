import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'seleccionar_punto_mapa_pantalla.dart';
import '../../../configuracion/app_config.dart';

class BusquedaDestinoPantalla extends StatefulWidget {
  const BusquedaDestinoPantalla({super.key});

  @override
  State<BusquedaDestinoPantalla> createState() =>
      _BusquedaDestinoPantallaState();
}

class _BusquedaDestinoPantallaState extends State<BusquedaDestinoPantalla>
    with SingleTickerProviderStateMixin {
  final TextEditingController _destinoController = TextEditingController();
  List<Map<String, dynamic>> _resultados = [];
  bool _cargando = false;
  LatLng? _ubicacionActual;

  //final String _googleApiKey = "AIzaSyDEJgMZLeYf381t_ud8o8o0aVI2U9VaMj4";
  final String _googleApiKey = AppConfig.googleMapsApiKey;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _obtenerUbicacionActual();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _obtenerUbicacionActual() async {
    final pos = await Geolocator.getCurrentPosition();
    setState(() {
      _ubicacionActual = LatLng(pos.latitude, pos.longitude);
    });
  }

  Future<void> _buscarLugar(String query) async {
    if (query.isEmpty || _ubicacionActual == null) {
      setState(() => _resultados = []);
      return;
    }

    setState(() => _cargando = true);

    final lat = _ubicacionActual!.latitude;
    final lng = _ubicacionActual!.longitude;

    final url =
        'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$query&key=$_googleApiKey&language=es&location=$lat,$lng&radius=50000&components=country:ni';

    final respuesta = await http.get(Uri.parse(url));

    if (respuesta.statusCode == 200) {
      final data = json.decode(respuesta.body);
      final predictions = data['predictions'] as List;

      // Obtener detalles y calcular distancia para cada lugar
      final List<Map<String, dynamic>> resultadosConDistancia = [];

      for (var prediction in predictions) {
        final placeId = prediction['place_id'];
        final detailsUrl =
            'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=$_googleApiKey&language=es&fields=geometry';

        try {
          final detailsResponse = await http.get(Uri.parse(detailsUrl));
          if (detailsResponse.statusCode == 200) {
            final detailsData = json.decode(detailsResponse.body);
            final location = detailsData['result']['geometry']['location'];

            // Calcular distancia usando la fórmula de Haversine
            final distanciaMetros = Geolocator.distanceBetween(
              lat,
              lng,
              location['lat'],
              location['lng'],
            );

            resultadosConDistancia.add({
              'prediction': prediction,
              'distancia_metros': distanciaMetros,
              'distancia_km': distanciaMetros / 1000,
              'lat': location['lat'],
              'lng': location['lng'],
            });
          }
        } catch (e) {
          debugPrint('Error obteniendo detalles: $e');
          // Si falla, agregarlo sin distancia
          resultadosConDistancia.add({
            'prediction': prediction,
            'distancia_metros': double.infinity,
            'distancia_km': double.infinity,
          });
        }
      }

      // Ordenar por distancia (más cercano primero)
      resultadosConDistancia
          .sort((a, b) => a['distancia_metros'].compareTo(b['distancia_metros']));

      setState(() {
        _resultados = resultadosConDistancia;
        _cargando = false;
      });
      _animController.forward(from: 0);
    } else {
      setState(() => _cargando = false);
    }
  }

  Future<void> _obtenerDetalles(
    String placeId,
    String descripcion, {
    double? lat,
    double? lng,
  }) async {
    // Si ya tenemos las coordenadas, usarlas directamente
    if (lat != null && lng != null) {
      if (mounted) {
        Navigator.pop(context, {
          'direccion': descripcion,
          'lat': lat,
          'lng': lng,
        });
      }
      return;
    }

    // Si no, obtener detalles del API
    final url =
        'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=$_googleApiKey&language=es';
    final respuesta = await http.get(Uri.parse(url));

    if (respuesta.statusCode == 200) {
      final data = json.decode(respuesta.body);
      final ubicacion = data['result']['geometry']['location'];

      if (mounted) {
        Navigator.pop(context, {
          'direccion': descripcion,
          'lat': ubicacion['lat'],
          'lng': ubicacion['lng'],
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFF3F5), Color(0xFFFFFFFF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 🔹 Barra superior con sombra
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(18),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.redAccent,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      "Elegir destino",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // 🔍 Campo de búsqueda
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _destinoController,
                    onChanged: _buscarLugar,
                    decoration: InputDecoration(
                      hintText: "¿A dónde quieres ir?",
                      hintStyle: const TextStyle(color: Colors.grey),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.redAccent,
                      ),
                      suffixIcon: _destinoController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, color: Colors.grey),
                              onPressed: () {
                                _destinoController.clear();
                                setState(() => _resultados = []);
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // 🔹 Lista de resultados
              Expanded(
                child: _cargando
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Colors.redAccent,
                          strokeWidth: 4,
                        ),
                      )
                    : _resultados.isEmpty
                    ? _contenidoInicial()
                    : FadeTransition(
                        opacity: _fadeAnim,
                        child: ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: _resultados.length,
                          itemBuilder: (context, i) =>
                              _tarjetaLugar(_resultados[i]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 🔸 Widget de contenido inicial
  Widget _contenidoInicial() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Botón del mapa más integrado
            InkWell(
              onTap: () async {
                final resultado = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SeleccionarPuntoMapaPantalla(),
                  ),
                );
                if (resultado != null && mounted) {
                  Navigator.pop(context, resultado);
                }
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF6B9D), Color(0xFFFF8E53)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.redAccent.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: const [
                    Icon(Icons.map_outlined, color: Colors.white, size: 28),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Seleccionar en el mapa",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "Elige tu destino directamente en el mapa",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Sección de sugerencias
            const Text(
              "Lugares populares",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),

            _sugerenciaLugar(
              Icons.local_hospital,
              "Hospitales",
              "Encuentra el hospital más cercano",
            ),
            const SizedBox(height: 8),
            _sugerenciaLugar(
              Icons.shopping_cart,
              "Supermercados",
              "Ir de compras",
            ),
            const SizedBox(height: 8),
            _sugerenciaLugar(
              Icons.restaurant,
              "Restaurantes",
              "Lugares para comer",
            ),
            const SizedBox(height: 8),
            _sugerenciaLugar(
              Icons.local_gas_station,
              "Gasolineras",
              "Puntos de combustible",
            ),
          ],
        ),
      ),
    );
  }

  // Widget para cada sugerencia
  Widget _sugerenciaLugar(IconData icono, String titulo, String subtitulo) {
    return InkWell(
      onTap: () {
        _destinoController.text = titulo;
        _buscarLugar(titulo);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF2F4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icono, color: Colors.redAccent, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitulo,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // 🔸 Tarjeta para cada lugar
  Widget _tarjetaLugar(Map<String, dynamic> resultado) {
    final prediction = resultado['prediction'];
    final distanciaKm = resultado['distancia_km'] as double;
    final lat = resultado['lat'] as double?;
    final lng = resultado['lng'] as double?;

    // Formatear distancia
    String distanciaTexto;
    if (distanciaKm < 1) {
      distanciaTexto = '${(distanciaKm * 1000).round()} m';
    } else if (distanciaKm < 10) {
      distanciaTexto = '${distanciaKm.toStringAsFixed(1)} km';
    } else {
      distanciaTexto = '${distanciaKm.round()} km';
    }

    return InkWell(
      onTap: () => _obtenerDetalles(
        prediction['place_id'],
        prediction['description'],
        lat: lat,
        lng: lng,
      ),
      splashColor: Colors.redAccent.withOpacity(0.1),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF2F4),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.place_rounded,
                color: Colors.redAccent,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prediction['structured_formatting']['main_text'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    prediction['structured_formatting']['secondary_text'] ?? '',
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Badge de distancia
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFE8EE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.directions_walk,
                    size: 14,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    distanciaTexto,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
