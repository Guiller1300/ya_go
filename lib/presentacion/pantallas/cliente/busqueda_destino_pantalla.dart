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
  List<dynamic> _resultados = [];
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
      setState(() {
        _resultados = data['predictions'];
        _cargando = false;
      });
      _animController.forward(from: 0);
    } else {
      setState(() => _cargando = false);
    }
  }

  Future<void> _obtenerDetalles(String placeId, String descripcion) async {
    final url =
        'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=$_googleApiKey&language=es';
    final respuesta = await http.get(Uri.parse(url));

    if (respuesta.statusCode == 200) {
      final data = json.decode(respuesta.body);
      final ubicacion = data['result']['geometry']['location'];

      Navigator.pop(context, {
        'direccion': descripcion,
        'lat': ubicacion['lat'],
        'lng': ubicacion['lng'],
      });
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

              const SizedBox(height: 15),

              // 🔸 Botón buscar punto en el mapa
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: InkWell(
                  onTap: () async {
                    final resultado = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const SeleccionarPuntoMapaPantalla(),
                      ),
                    );
                    if (resultado != null) Navigator.pop(context, resultado);
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE4E8),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.map_rounded, color: Colors.redAccent),
                        SizedBox(width: 8),
                        Text(
                          "Buscar punto en el mapa",
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 15),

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
                    ? _sinResultados()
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

  // 🔸 Widget si no hay resultados
  Widget _sinResultados() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.location_off, size: 80, color: Colors.grey),
          SizedBox(height: 10),
          Text(
            "No se encontraron lugares",
            style: TextStyle(
              color: Colors.grey,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // 🔸 Tarjeta para cada lugar
  Widget _tarjetaLugar(dynamic lugar) {
    return InkWell(
      onTap: () => _obtenerDetalles(lugar['place_id'], lugar['description']),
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
                    lugar['structured_formatting']['main_text'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    lugar['structured_formatting']['secondary_text'] ?? '',
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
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
