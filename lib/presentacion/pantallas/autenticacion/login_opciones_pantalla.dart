import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
//import '../../servicios/api_autenticacion.dart';
import '../../../servicios/google_auth_servicio.dart';

class InicioSesionPantalla extends StatefulWidget {
  const InicioSesionPantalla({super.key});

  @override
  State<InicioSesionPantalla> createState() => _InicioSesionPantallaState();
}

class _InicioSesionPantallaState extends State<InicioSesionPantalla> {
  bool _cargando = false;

  void _continuarConCorreo() {
    context.go('/telefono');
  }

  void _continuarConGoogle() async {
    setState(() => _cargando = true);

    final respuesta = await GoogleAuthServicio.iniciarSesionConGoogle(context);

    setState(() => _cargando = false);

    if (respuesta != null) {
      // Si la autenticación fue exitosa, podés guardar sesión o redirigir
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('✅ Bienvenido con Google')));

      // Ejemplo: redirigir al inicio
      context.go('/inicio');
    }
  }

  /*void _continuarConGoogle() async {
    setState(() => _cargando = true);

    // Aquí más adelante integrarás el paquete google_sign_in
    // y luego enviarás el idToken a ApiAutenticacion.loginConGoogle()

    await Future.delayed(const Duration(seconds: 2)); // simula espera
    setState(() => _cargando = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Login con Google aún no implementado")),
    );
  }*/

  void _continuarConClave() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Inicio con clave no habilitado")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alto = MediaQuery.of(context).size.height;
    final ancho = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo principal
                SizedBox(
                  height: alto * 0.18,
                  child: Image.asset(
                    'assets/images/logotipo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 30),

                const Text(
                  "Bienvenido a YA!GO",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Solicita tu mototaxi fácil y rápido",
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 50),

                // Botones principales
                _botonAcceso(
                  icono: Icons.mail_outline,
                  texto: "Continuar con correo",
                  colorFondo: Colors.black87,
                  colorTexto: Colors.white,
                  accion: _continuarConCorreo,
                ),
                const SizedBox(height: 15),
                _botonAcceso(
                  icono: Icons.account_circle_outlined,
                  texto: "Continuar con Google",
                  colorFondo: Colors.white,
                  colorTexto: Colors.black87,
                  borde: Colors.black54,
                  accion: _continuarConGoogle,
                ),
                const SizedBox(height: 15),
                _botonAcceso(
                  icono: Icons.lock_outline,
                  texto: "Continuar con clave de acceso",
                  colorFondo: Colors.white,
                  colorTexto: Colors.black87,
                  borde: Colors.black26,
                  accion: _continuarConClave,
                ),

                const SizedBox(height: 40),

                if (_cargando)
                  const CircularProgressIndicator(color: Colors.redAccent),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _botonAcceso({
    required IconData icono,
    required String texto,
    required Color colorFondo,
    required Color colorTexto,
    Color? borde,
    required VoidCallback accion,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: OutlinedButton.icon(
        icon: Icon(icono, color: colorTexto, size: 24),
        label: Text(texto, style: TextStyle(fontSize: 16, color: colorTexto)),
        onPressed: accion,
        style: OutlinedButton.styleFrom(
          backgroundColor: colorFondo,
          side: borde != null
              ? BorderSide(color: borde, width: 1.2)
              : BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
