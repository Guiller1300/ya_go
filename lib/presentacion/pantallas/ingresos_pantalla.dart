import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_yago_1/presentacion/widgets/menu_lateral.dart';
import 'package:flutter_yago_1/presentacion/widgets/navbar_superior.dart';

class IngresosPantalla extends StatefulWidget {
  const IngresosPantalla({super.key});

  @override
  State<IngresosPantalla> createState() => _IngresosPantallaState();
}

class _IngresosPantallaState extends State<IngresosPantalla> with SingleTickerProviderStateMixin {
  String filtroSeleccionado = 'Día';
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
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fechaActual = DateFormat('d MMM yyyy', 'es_ES').format(DateTime.now());
    final desplazamiento = menuAbierto ? 270.0 : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: Stack(
        children: [
          // NAVBAR superior fijo
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: NavbarSuperior(
              onMenuPressed: toggleMenu,
              onSettingsPressed: () {},
              mostrarEstado: false,
              titulo: 'Mis ingresos',
            ),
          ),

          // FONDO GRIS para cerrar menú (DEBAJO del menú)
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

          // MENÚ LATERAL (encima del fondo gris)
          Positioned(
            top: 60,
            left: 0,
            bottom: 0,
            child: SlideTransition(
              position: _slideAnimation,
              child: const SizedBox(
                width: 270,
                child: MenuLateralYAgo(),
              ),
            ),
          ),

          // CONTENIDO PRINCIPAL desplazado
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            top: 60,
            left: desplazamiento,
            right: -desplazamiento,
            bottom: 0,
            child: _buildContenido(fechaActual),
          ),
        ],
      ),
    );
  }

  Widget _buildContenido(String fechaActual) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final anchoPantalla = constraints.maxWidth;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const SizedBox(height: 16),
              _buildFiltroSelector(),
              const SizedBox(height: 12),
              Text(
                fechaActual,
                style: const TextStyle(fontSize: 16, color: Colors.black54),
              ),
              const SizedBox(height: 12),

              // TARJETA DE INGRESOS
              Container(
                width: anchoPantalla < 400 ? double.infinity : 360,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    )
                  ],
                ),
                child: const Column(
                  children: [
                    Text(
                      '0.00',
                      style: TextStyle(fontSize: 50, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    SizedBox(height: 8),
                    Icon(Icons.home_outlined, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text(
                      'Solicitudes sin completar',
                      style: TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              Divider(color: Colors.grey.shade300),

              ListTile(
                leading: const Icon(Icons.check_box_outlined, color: Colors.black54),
                title: const Text('Historial de solicitudes de viajes'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  // Acción de navegación
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFiltroSelector() {
    final filtros = ['Día', 'Semana', 'Mes'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: filtros.map((filtro) {
        final seleccionado = filtro == filtroSeleccionado;
        return GestureDetector(
          onTap: () => setState(() => filtroSeleccionado = filtro),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 6),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: seleccionado ? const Color(0xffE84E4E) : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: seleccionado ? const Color(0xffE84E4E) : Colors.grey.shade300,
              ),
              boxShadow: seleccionado
                  ? [
                      BoxShadow(
                        color: Colors.pink.withAlpha(130),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ]
                  : [],
            ),
            child: Text(
              filtro,
              style: TextStyle(
                color: seleccionado ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
