import 'package:flutter/material.dart';
import 'package:flutter_yago_1/presentacion/widgets/menu_lateral.dart';
import 'package:flutter_yago_1/presentacion/widgets/navbar_superior.dart';

class SeguridadPantalla extends StatefulWidget {
  const SeguridadPantalla({super.key});

  @override
  State<SeguridadPantalla> createState() => _SeguridadPantallaState();
}

class _SeguridadPantallaState extends State<SeguridadPantalla> with SingleTickerProviderStateMixin {
  bool menuAbierto = false;
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _slideAnimation = Tween<Offset>(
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
  Widget build(BuildContext context) {
    final desplazamiento = menuAbierto ? 270.0 : 0.0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // NAVBAR
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: NavbarSuperior(
              onMenuPressed: toggleMenu,
              onSettingsPressed: () {},
              mostrarEstado: false,
              titulo: 'Seguridad',
            ),
          ),

          // Fondo gris detrás del menú
          if (menuAbierto)
            Positioned.fill(
              child: GestureDetector(
                onTap: cerrarMenu,
                child: Container(
                  margin: const EdgeInsets.only(top: 60),
                  color: Colors.black.withAlpha(130),
                ),
              ),
            ),

          // MENÚ LATERAL
          Positioned(
            top: 60,
            left: 0,
            bottom: 0,
            child: SlideTransition(
              position: _slideAnimation,
              child: SizedBox(
                width: 270,
                child: MenuLateralYAgo(
                  onItemSelected: cerrarMenu, // ← clave
                ),
              ),
            ),
          ),

          // CONTENIDO desplazado
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            top: 60,
            left: desplazamiento,
            right: -desplazamiento,
            bottom: 0,
            child: _buildContenido(),
          ),
        ],
      ),
    );
  }

  Widget _buildContenido() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: const [
          SizedBox(height: 16),
          Text('Pantalla de Seguridad', style: TextStyle(fontSize: 24)),
          SizedBox(height: 20),
          Text('Aquí irá tu contenido de seguridad.'),
        ],
      ),
    );
  }
}
