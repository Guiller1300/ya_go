import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_yago_1/presentacion/widgets/menu_lateral.dart';
import 'package:go_router/go_router.dart';
import '../../proveedores/usuario_proveedor.dart';

class InicioPantalla extends ConsumerStatefulWidget {
  const InicioPantalla({super.key});

  @override
  ConsumerState<InicioPantalla> createState() => _InicioPantallaState();
}

class _InicioPantallaState extends ConsumerState<InicioPantalla>
    with SingleTickerProviderStateMixin {
  bool menuAbierto = false;
  bool disponible = true;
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

  void cambiarEstadoDisponibilidad() {
    setState(() {
      disponible = !disponible;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(usuarioProveedor);
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool esDispositivoMovil = screenWidth < 600;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Capa gris que cierra el menú al tocar
          if (menuAbierto)
            GestureDetector(
              onTap: cerrarMenu,
              child: Container(color: Colors.black.withAlpha(130)),
            ),

          // Menú lateral deslizable
          SlideTransition(
            position: _animation,
            child: const SafeArea(
              child: Material(
                elevation: 4,
                child: SizedBox(width: 270, child: MenuLateralYAgo()),
              ),
            ),
          ),

          // Contenido principal
          SafeArea(
            child: Column(
              children: [
                // AppBar personalizado
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.menu, color: Colors.black87),
                        onPressed: toggleMenu,
                      ),
                      ElevatedButton(
                        onPressed: cambiarEstadoDisponibilidad,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: disponible
                              ? Colors.green
                              : const Color(0xffE84E4E),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: Text(
                          disponible ? 'Disponible' : 'Ocupado',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.settings, color: Colors.black54),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),

                // Contenido central
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: esDispositivoMovil
                                  ? double.infinity
                                  : 500,
                            ),
                            child: Column(
                              children: [
                                const SizedBox(height: 20),
                                Image.asset(
                                  'assets/images/logotipo.png',
                                  height: 180,
                                ),
                                if (usuario != null) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    '👤 ${usuario.nombre}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '📧 ${usuario.correo}',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                ],
                                const Text(
                                  'Permitir el acceso a tu ubicación en todo momento',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Usamos tu ubicación para:\n'
                                  '- Encontrar las mejores solicitudes para ti\n'
                                  '- Mostrar tu tiempo de llegada\n'
                                  '- Visualizar tu ruta en el mapa',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.black54,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 24),
                                ElevatedButton(
                                  onPressed: () {},
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xffFF3366),
                                    minimumSize: const Size.fromHeight(50),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: const Text(
                                    'Ir a la Configuración',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

      // Barra de navegación inferior
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        onTap: (index) {
          switch (index) {
            case 0:
              context.go('/ingresos');
              break;
            case 1:
              context.go('/solicitud');
              break;
            case 2:
              context.go('/priorizar');
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.attach_money),
            label: 'Ingresos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment),
            label: 'Solicitudes',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.star), label: 'Priorizar'),
        ],
      ),
    );
  }
}
