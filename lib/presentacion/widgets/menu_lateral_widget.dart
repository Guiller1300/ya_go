import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import '../../proveedores/usuario_proveedor.dart';
import '../../modelos/usuario.dart';
import '../../servicios/sesion_servicio.dart';

class MenuLateralWidget extends ConsumerWidget {
  const MenuLateralWidget({super.key});

  static final Logger _logger = Logger();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuario = ref.watch(usuarioProveedor);

    // Log user roles
    _logger.i('Usuario actual: ${usuario?.email ?? 'No autenticado'}');
    _logger.i('Roles del usuario: ${usuario?.roles ?? []}');

    return Drawer(
      backgroundColor: const Color(0xFFFFF8FA),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(25),
          bottomRight: Radius.circular(25),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // 🌸 ENCABEZADO CON DEGRADADO
            _buildEncabezado(context, usuario),
            const SizedBox(height: 8),

            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _opcionMenu(Icons.security_rounded, 'Seguridad', () {}),
                  _opcionMenu(Icons.settings_rounded, 'Configuración', () {}),
                  _opcionMenu(Icons.help_outline_rounded, 'Ayuda', () {}),
                  _opcionMenu(Icons.support_agent_rounded, 'Soporte', () {}),
                  _opcionMenu(
                    Icons.notifications_active_rounded,
                    'Notificaciones',
                    () {},
                  ),
                  const Divider(thickness: 1, indent: 20, endIndent: 20),
                  _opcionMenu(Icons.info_outline_rounded, 'Acerca de YA!GO', () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'YA!GO App',
                      applicationVersion: '1.0.0',
                      applicationIcon: Image.asset(
                        'assets/images/logotipo.png',
                        height: 40,
                      ),
                      children: const [
                        Text(
                          'Plataforma de transporte inteligente para mototaxis en Managua — SITRAVNIC 2025',
                          style: TextStyle(fontSize: 14),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),

            // 🚪 CERRAR SESIÓN
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: ElevatedButton.icon(
                onPressed: () async {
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
                        'Tu sesión se cerrará y deberás iniciar nuevamente.',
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
                            backgroundColor: const Color(0xFFFF3366),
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
                    ref.read(usuarioProveedor.notifier).limpiarUsuario();
                    await SesionServicio.cerrarSesion(context);
                    if (context.mounted) context.go('/inicio_sesion');
                  }
                },
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                label: const Text(
                  'Cerrar sesión',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF3366),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            // 📦 PIE DE VERSIÓN
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'YA!GO v1.0.0',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 13,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🧩 ENCABEZADO
  Widget _buildEncabezado(BuildContext context, Usuario? usuario) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFF6699), Color(0xFFFF3366)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(topRight: Radius.circular(25)),
      ),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 40,
            backgroundImage: AssetImage('assets/images/perfil.png'),
          ),
          const SizedBox(height: 12),

          Text(
            _obtenerNombre(usuario),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            usuario?.telefono ??
                usuario?.email ??
                'Sin información de contacto',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),

          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, color: Colors.lightGreenAccent, size: 10),
                SizedBox(width: 5),
                Text(
                  "En línea",
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),

          // 🌟 Botón modo conductor
          ElevatedButton.icon(
            onPressed: () {
              // Verificar si el usuario tiene rol de conductor
              final roles = usuario?.roles ?? [];
              _logger.i('Verificando roles para Modo Conductor: $roles');

              if (roles.contains('Conductor')) {
                _logger.i(
                  'Usuario tiene rol Conductor - Navegando a /conductor/inicio',
                );
                // Navegar a la pantalla de conductor
                context.go('/conductor/inicio');
              } else {
                _logger.w(
                  'Usuario NO tiene rol Conductor - Mostrando mensaje de error',
                );
                // Mostrar mensaje si no es conductor
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('🚫 No tienes permisos de conductor'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            icon: const Icon(Icons.electric_moped_rounded, size: 20),
            label: const Text('Modo Conductor'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFFFF3366),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  // 🧩 Opción de menú con efecto visual
  Widget _opcionMenu(IconData icono, String texto, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      splashColor: const Color(0xFFFFE2E9),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEF2),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(10),
              child: Icon(icono, color: const Color(0xFFFF3366), size: 22),
            ),
            const SizedBox(width: 15),
            Text(
              texto,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🧩 Obtener nombre completo
  String _obtenerNombre(Usuario? u) {
    if (u == null) return 'Invitado';
    if ((u.nombre?.isNotEmpty ?? false) || (u.apellido?.isNotEmpty ?? false)) {
      return '${u.nombre ?? ''} ${u.apellido ?? ''}'.trim();
    }
    return u.email ?? 'Usuario YA!GO';
  }
}
