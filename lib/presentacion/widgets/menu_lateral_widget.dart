import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../proveedores/usuario_proveedor.dart';
import '../../modelos/usuario.dart';
import '../../servicios/sesion_servicio.dart';

class MenuLateralWidget extends ConsumerWidget {
  const MenuLateralWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuario = ref.watch(usuarioProveedor);

    return Drawer(
      backgroundColor: Colors.grey[50],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(25),
          bottomRight: Radius.circular(25),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔹 ENCABEZADO ROJO
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                borderRadius: BorderRadius.only(topRight: Radius.circular(25)),
              ),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundImage: AssetImage('assets/img/perfil.png'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _obtenerNombre(usuario),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    usuario?.telefono ?? usuario?.email ?? '',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      5,
                      (i) => const Icon(
                        Icons.star_rounded,
                        color: Color(0xFFFFD700),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 25,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('🚗 Modo conductor activado'),
                        ),
                      );
                    },
                    child: const Text('Modo Conductor'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // 🔹 OPCIONES DE MENÚ
            _opcionMenu(Icons.security, 'Seguridad', () {
              Navigator.pop(context);
            }),
            _opcionMenu(Icons.settings, 'Configuración', () {
              Navigator.pop(context);
            }),
            _opcionMenu(Icons.help_outline, 'Ayuda', () {
              Navigator.pop(context);
            }),
            _opcionMenu(Icons.support_agent, 'Soporte', () {
              Navigator.pop(context);
            }),
            _opcionMenu(Icons.notifications, 'Notificaciones', () {
              Navigator.pop(context);
            }),

            const Divider(),

            // 🚪 CERRAR SESIÓN CON CONFIRMACIÓN
            _opcionMenu(Icons.logout, 'Cerrar sesión', () async {
              final confirmar = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: const Text(
                    '¿Deseas cerrar sesión?',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: const Text(
                    'Tu sesión actual se cerrará y deberás volver a iniciar para continuar.',
                    style: TextStyle(fontSize: 15),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text(
                        'Cancelar',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Sí, cerrar'),
                    ),
                  ],
                ),
              );

              if (confirmar == true) {
                Navigator.pop(context); // cierra el menú lateral
                ref.read(usuarioProveedor.notifier).limpiarUsuario();
                await SesionServicio.cerrarSesion(context);
              }
            }),

            const Spacer(),

            // 🔹 PIE DE VERSIÓN
            Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: Text(
                  'YA!GO v1.0.0',
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🧩 Obtener nombre
  String _obtenerNombre(Usuario? u) {
    if (u == null) return 'Invitado';
    if (u.nombre != null && u.apellido != null)
      return '${u.nombre} ${u.apellido}';
    return u.nombre ?? u.email ?? 'Usuario';
  }

  // 🧩 Crear opción del menú
  Widget _opcionMenu(IconData icono, String texto, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icono, color: Colors.redAccent),
      title: Text(
        texto,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
      onTap: onTap,
    );
  }
}
