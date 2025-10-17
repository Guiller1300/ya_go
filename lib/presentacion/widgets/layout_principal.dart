// layout_principal.dart
import 'package:flutter/material.dart';
import '../widgets/navbar_superior.dart';
import '../widgets/menu_lateral.dart';

class LayoutPrincipal extends StatefulWidget {
  final Widget child;
  final String titulo;
  final bool mostrarEstado;

  const LayoutPrincipal({
    super.key,
    required this.child,
    required this.titulo,
    this.mostrarEstado = false,
  });

  @override
  State<LayoutPrincipal> createState() => _LayoutPrincipalState();
}

class _LayoutPrincipalState extends State<LayoutPrincipal> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  bool menuAbierto = false;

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
      body: Stack(
        children: [
          // Navbar superior
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: NavbarSuperior(
              onMenuPressed: toggleMenu,
              onSettingsPressed: () {},
              mostrarEstado: widget.mostrarEstado,
              titulo: widget.titulo,
            ),
          ),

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

          Positioned(
            top: 60,
            left: 0,
            bottom: 0,
            child: SlideTransition(
              position: _slideAnimation,
              child: SizedBox(
                width: 270,
                child: MenuLateralYAgo(
                  onItemSelected: cerrarMenu,
                ),
              ),
            ),
          ),

          // Pantalla actual
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            top: 60,
            left: desplazamiento,
            right: -desplazamiento,
            bottom: 0,
            child: widget.child,
          ),
        ],
      ),
    );
  }
}
