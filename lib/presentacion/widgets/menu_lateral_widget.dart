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
                  _opcionMenu(Icons.person_rounded, 'Mi Perfil', () {
                    context.pop(); // Cerrar drawer
                    context.push('/perfil_pasajero');
                  }),
                  _opcionMenu(Icons.history_rounded, 'Mis Viajes', () {
                    context.pop(); // Cerrar drawer
                    context.push('/mis_viajes');
                  }),
                  _opcionMenu(Icons.security_rounded, 'Seguridad', () {
                    context.pop();
                    _mostrarPantallaPlaceholder(
                      context,
                      'Seguridad',
                      Icons.security_rounded,
                      [
                        'Contactos de emergencia',
                        'Compartir ubicación en tiempo real',
                        'Verificación de identidad del conductor',
                        'Historial de viajes para tu seguridad',
                        'Configurar PIN de seguridad',
                        'Llamada de emergencia rápida (118)',
                      ],
                    );
                  }),
                  _opcionMenu(Icons.settings_rounded, 'Configuración', () {
                    context.pop();
                    _mostrarPantallaPlaceholder(
                      context,
                      'Configuración',
                      Icons.settings_rounded,
                      [
                        'Modo oscuro',
                        'Idioma de la aplicación',
                        'Notificaciones push',
                        'Permisos de ubicación',
                        'Métodos de pago',
                        'Preferencias de viaje',
                        'Privacidad y datos',
                      ],
                    );
                  }),
                  _opcionMenu(Icons.help_outline_rounded, 'Ayuda', () {
                    context.pop();
                    _mostrarPantallaPlaceholder(
                      context,
                      'Ayuda',
                      Icons.help_outline_rounded,
                      [
                        '¿Cómo solicitar un viaje?',
                        '¿Cómo cancelar un viaje?',
                        '¿Cómo calificar a un conductor?',
                        'Preguntas frecuentes (FAQ)',
                        'Tutoriales de la app',
                        'Políticas de uso',
                      ],
                    );
                  }),
                  _opcionMenu(Icons.support_agent_rounded, 'Soporte', () {
                    context.pop();
                    _mostrarPantallaPlaceholder(
                      context,
                      'Soporte',
                      Icons.support_agent_rounded,
                      [
                        'Chat en vivo con soporte',
                        'Reportar un problema',
                        'Contactar por correo: soporte@yago.com',
                        'Teléfono de soporte: +505 1234-5678',
                        'Horario de atención: 24/7',
                        'Enviar comentarios',
                      ],
                    );
                  }),
                  _opcionMenu(
                    Icons.notifications_active_rounded,
                    'Notificaciones',
                    () {
                      context.pop();
                      _mostrarPantallaPlaceholder(
                        context,
                        'Notificaciones',
                        Icons.notifications_active_rounded,
                        [
                          'Notificaciones de viajes',
                          'Promociones y ofertas',
                          'Actualizaciones de la app',
                          'Recordatorios de seguridad',
                          'Mensajes del conductor',
                          'Alertas de tarifa',
                        ],
                      );
                    },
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
          CircleAvatar(
            radius: 40,
            backgroundImage: const AssetImage('assets/images/perfil.png'),
            foregroundImage: usuario?.fotoUrl != null
                ? NetworkImage(usuario!.fotoUrl!)
                : null,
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

  // 🧩 Mostrar pantalla placeholder
  void _mostrarPantallaPlaceholder(
    BuildContext context,
    String titulo,
    IconData icono,
    List<String> items,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Column(
          children: [
            // Drag Handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF6699), Color(0xFFFF3366)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(25),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(icono, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Badge "Próximamente"
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEF2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFF3366).withOpacity(0.3),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.rocket_launch, color: Color(0xFFFF3366), size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Próximamente disponible',
                    style: TextStyle(
                      color: Color(0xFFFF3366),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            // Lista de items
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8FA),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: Colors.grey.shade200,
                      ),
                    ),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEEF2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.check_circle_outline,
                          color: Color(0xFFFF3366),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        items[index],
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      trailing: Icon(
                        Icons.lock_outline,
                        color: Colors.grey.shade400,
                        size: 18,
                      ),
                    ),
                  );
                },
              ),
            ),

            // Footer
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    'Estamos trabajando para traerte estas funcionalidades',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF3366),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Entendido',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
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
