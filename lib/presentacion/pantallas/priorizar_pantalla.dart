import 'package:flutter/material.dart';
import 'package:flutter_yago_1/presentacion/widgets/menu_lateral.dart';

class PriorizarPantalla extends StatefulWidget {
  const PriorizarPantalla({super.key});

  @override
  State<PriorizarPantalla> createState() => _PriorizarPantallaState();
}

class _PriorizarPantallaState extends State<PriorizarPantalla>
    with SingleTickerProviderStateMixin {
  bool menuAbierto = false;
  bool disponible = false;
  late AnimationController _controller;
  late Animation<Offset> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animation = Tween<Offset>(
      begin: const Offset(-1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  void toggleMenu() {
    setState(() {
      menuAbierto = !menuAbierto;
      if (menuAbierto) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  void cerrarMenu() {
    setState(() {
      menuAbierto = false;
      _controller.reverse();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool esMovil = screenWidth < 600;

    return Scaffold(
      body: Stack(
        children: [
          if (menuAbierto)
            GestureDetector(
              onTap: cerrarMenu,
              child: Container(
                color: Colors.black.withAlpha(130),
              ),
            ),

          // Menú lateral
          SlideTransition(
            position: _animation,
            child: const SafeArea(
              child: Material(
                elevation: 4,
                child: SizedBox(
                  width: 270,
                  child: MenuLateralYAgo(),
                ),
              ),
            ),
          ),

          // Contenido principal con navbar superior
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.menu),
                        onPressed: toggleMenu,
                      ),
                      const Text(
                        "Prioridad",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.settings),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),

                // Contenido central
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: esMovil ? double.infinity : 500,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(120),
                                    blurRadius: 8,
                                  )
                                ],
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Text("Prioridad: ", style: TextStyle(fontSize: 18)),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.green.shade600,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Text(
                                          "Alta",
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  _buildIndicador("Reseñas: Medias", 0.6),
                                  _buildIndicador("Experiencia: Profesional", 0.9),
                                  _buildIndicador("Reputación: Buena", 0.8),
                                  _buildIndicador("Frecuencia de viaje: Alta", 0.85),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: const Column(
                                children: [
                                  Text("441 viajes", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
                                  SizedBox(height: 8),
                                  Text("50 reseñas", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.black54)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text("Últimas reseñas", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            _buildResena("Fue excelente, conductor amable", "25.07.2025"),
                            _buildResena("Excelente atención", "24.07.2025"),
                            _buildResena("Muy profesional", "22.07.2025"),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildIndicador(String titulo, double progreso) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: progreso,
            backgroundColor: Colors.grey.shade300,
            color: Colors.green,
            minHeight: 8,
            borderRadius: BorderRadius.circular(12),
          ),
        ],
      ),
    );
  }

  Widget _buildResena(String comentario, String fecha) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: const CircleAvatar(
          child: Icon(Icons.emoji_emotions_outlined),
        ),
        title: const Text("Pasajero"),
        subtitle: Text(comentario),
        trailing: Text(fecha, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ),
    );
  }
}
