import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../servicios/sesion_servicio.dart';

class MenuLateralCliente extends StatelessWidget {
  const MenuLateralCliente({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              color: Color.fromARGB(255, 68, 56, 57),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                CircleAvatar(
                  radius: 28,
                  backgroundImage: AssetImage('assets/images/avatar.png'),
                ),
                SizedBox(height: 10),
                Text(
                  'Bienvenido a YA!GO',
                  style: TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          _crearOpcion(context, Icons.home, 'Inicio', '/inicio'),
          _crearOpcion(context, Icons.security, 'Seguridad', '/seguridad'),
          _crearOpcion(context, Icons.help_outline, 'Soporte', '/soporte'),
          _crearOpcion(
            context,
            Icons.settings,
            'Configuración',
            '/configuracion',
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Cerrar sesión'),
            onTap: () async {
              await SesionServicio.cerrarSesion(context);
              context.go('/inicio_sesion');
            },
          ),
        ],
      ),
    );
  }

  Widget _crearOpcion(
    BuildContext context,
    IconData icono,
    String titulo,
    String ruta,
  ) {
    return ListTile(
      leading: Icon(icono, color: Colors.black87),
      title: Text(titulo),
      onTap: () {
        Navigator.pop(context); // cierra el Drawer
        context.go(ruta);
      },
    );
  }
}
