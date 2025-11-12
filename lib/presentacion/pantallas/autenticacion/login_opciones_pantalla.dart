import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../servicios/google_auth_servicio.dart';
import '../../../proveedores/usuario_proveedor.dart';

class LoginOpcionesPantalla extends ConsumerStatefulWidget {
  const LoginOpcionesPantalla({super.key});

  @override
  ConsumerState<LoginOpcionesPantalla> createState() =>
      _LoginOpcionesPantallaState();
}

class _LoginOpcionesPantallaState extends ConsumerState<LoginOpcionesPantalla> {
  bool _cargando = false;

  // 🔹 Iniciar sesión con Google (ya integrado con Riverpod)
  Future<void> _iniciarConGoogle() async {
    setState(() => _cargando = true);
    try {
      // 🔹 Inicia sesión con Google y recibe respuesta del backend
      final respuesta = await GoogleAuthServicio.iniciarSesionConGoogle(
        context,
        ref,
      );

      if (respuesta == null) {
        setState(() => _cargando = false);
        return;
      }

      // 🔹 Guarda el usuario y token en almacenamiento seguro
      ref
          .read(usuarioProveedor.notifier)
          .establecerUsuario(respuesta.usuario, token: respuesta.token);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Sesión iniciada correctamente'),
            backgroundColor: Colors.green,
          ),
        );

        // 🔹 Redirige a la pantalla de inicio
        context.go('/inicio');
      }
    } catch (e) {
      debugPrint('⚠️ Error al iniciar sesión con Google: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error al iniciar sesión: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _continuarConCorreo() => context.go('/telefono');

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFBE6EB), Color(0xFFF8EAF6)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 25),
              child: Column(
                children: [
                  // LOGO
                  Hero(
                    tag: 'logo_yago',
                    child: Image.asset(
                      'assets/images/logotipo.png',
                      width: size.width * 0.55,
                    ),
                  ),
                  const SizedBox(height: 30),

                  const Text(
                    "Bienvenido a",
                    style: TextStyle(fontSize: 20, color: Colors.black54),
                  ),
                  const Text(
                    "YA!GO",
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE53935),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 15),

                  const Text(
                    "Tu mototaxi más cerca que nunca 🚗",
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.black54,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 50),

                  // BOTONES PRINCIPALES
                  _botonPrincipal(
                    texto: "Continuar con Google",
                    color: Colors.white,
                    iconoPng: 'assets/icons/google.png',
                    textoColor: Colors.black87,
                    borde: Colors.black12,
                    sombra: true,
                    accion: _cargando ? null : _iniciarConGoogle,
                  ),
                  const SizedBox(height: 18),
                  _botonPrincipal(
                    texto: "Continuar con correo",
                    color: const Color(0xFFE53935),
                    iconoPng: 'assets/icons/mail.png',
                    textoColor: Colors.white,
                    sombra: true,
                    accion: _cargando ? null : _continuarConCorreo,
                  ),

                  const SizedBox(height: 40),

                  // Separador
                  Row(
                    children: const [
                      Expanded(child: Divider(color: Colors.black26)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          "¿Eres conductor?",
                          style: TextStyle(color: Colors.black45, fontSize: 13),
                        ),
                      ),
                      Expanded(child: Divider(color: Colors.black26)),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Botón de conductor
                  OutlinedButton.icon(
                    onPressed: _cargando ? null : () => context.go('/login_conductor'),
                    icon: const Icon(Icons.drive_eta, size: 22),
                    label: const Text(
                      'Iniciar sesión como conductor',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFE53935),
                      side: const BorderSide(color: Color(0xFFE53935), width: 2),
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  if (_cargando)
                    const CircularProgressIndicator(color: Colors.redAccent),

                  const SizedBox(height: 60),
                  const Text(
                    "YA!GO © 2025 — Todos los derechos reservados",
                    style: TextStyle(
                      color: Colors.black38,
                      fontSize: 12,
                      letterSpacing: 0.3,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _botonPrincipal({
    required String texto,
    required Color color,
    String? iconoPng,
    required Color textoColor,
    Color? borde,
    bool sombra = false,
    required VoidCallback? accion,
  }) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 400),
      opacity: _cargando ? 0.5 : 1.0,
      child: SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton(
          onPressed: accion,
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            elevation: sombra ? 5 : 0,
            shadowColor: Colors.black26,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: borde != null ? BorderSide(color: borde) : BorderSide.none,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (iconoPng != null)
                Image.asset(iconoPng, height: 24, width: 24),
              const SizedBox(width: 12),
              Text(
                texto,
                style: TextStyle(
                  color: textoColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
