import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import '../../../modelos/usuario.dart';
import '../../../proveedores/usuario_proveedor.dart';
import '../../../servicios/api_autenticacion.dart';
import '../../../servicios/sesion_servicio.dart';

// Utilidad para determinar ruta de inicio
String determinarRutaInicio(List<String> roles) {
  if (roles.contains('Conductor')) {
    return '/conductor/inicio';
  }
  return '/inicio';
}

class CompletarDatosPantalla extends ConsumerStatefulWidget {
  final String token;
  final String email;
  final String? userId;
  final String? nombre;
  final String? apellido;
  final String? rol;

  const CompletarDatosPantalla({
    super.key,
    required this.token,
    required this.email,
    this.userId,
    this.nombre,
    this.apellido,
    this.rol,
  });

  static final Logger _logger = Logger();

  @override
  ConsumerState<CompletarDatosPantalla> createState() =>
      _CompletarDatosPantallaState();
}

class _CompletarDatosPantallaState
    extends ConsumerState<CompletarDatosPantalla> {
  final _formKey = GlobalKey<FormState>();
  final _telefonoCtrl = TextEditingController();
  bool _guardando = false;

  Future<void> _guardarDatos() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);

    final ok = await ApiAutenticacion.actualizarTelefono(
      widget.email,
      _telefonoCtrl.text.trim(),
    );

    setState(() => _guardando = false);
    if (!mounted) return;

    if (ok) {
      // ✅ Guardar sesión completa con los datos finales
      final rol = widget.rol ?? 'Cliente';
      CompletarDatosPantalla._logger.i('Google login - Rol asignado: $rol');

      await SesionServicio.guardarSesion(
        token: widget.token,
        email: widget.email,
        rol: rol,
        userId: widget.userId,
        nombre: widget.nombre,
        apellido: widget.apellido,
        telefono: _telefonoCtrl.text.trim(),
        fotoUrl: null,
      );

      // Actualizar provider global para que el menú lateral tenga datos al instante
      final usuarioActualizado = Usuario(
        id: widget.userId ?? '',
        email: widget.email,
        nombre: widget.nombre,
        apellido: widget.apellido,
        telefono: _telefonoCtrl.text.trim(),
        fotoUrl: null,
        roles: [rol],
      );
      await ref
          .read(usuarioProveedor.notifier)
          .establecerUsuario(usuarioActualizado, token: widget.token);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Datos completados correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      // Determinar ruta según rol
      final rutaInicio = determinarRutaInicio([widget.rol ?? 'Cliente']);
      context.go(rutaInicio);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ No se pudo actualizar el teléfono'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),

                // 🔹 LOGO
                Hero(
                  tag: 'logo_yago',
                  child: Image.asset('assets/images/logotipo.png', width: 120),
                ),
                const SizedBox(height: 10),

                const Text(
                  "Completar datos",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFE53935),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  "Verifica tu información antes de continuar",
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 30),

                // 🩷 CARD CON FORMULARIO
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _campoSoloLectura(
                          label: "Nombre",
                          icono: Icons.person_outline,
                          valor: widget.nombre ?? 'No disponible',
                        ),
                        const SizedBox(height: 15),

                        _campoSoloLectura(
                          label: "Apellido",
                          icono: Icons.person_outline,
                          valor: widget.apellido ?? 'No disponible',
                        ),
                        const SizedBox(height: 15),

                        _campoSoloLectura(
                          label: "Correo electrónico",
                          icono: Icons.email_outlined,
                          valor: widget.email,
                        ),
                        const SizedBox(height: 15),

                        // Campo teléfono editable
                        TextFormField(
                          controller: _telefonoCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: "Número de teléfono",
                            prefixIcon: const Icon(
                              Icons.phone_android,
                              color: Colors.pinkAccent,
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Campo requerido';
                            }
                            if (v.length < 8) {
                              return 'Debe tener al menos 8 dígitos';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 30),
                        _botonGuardar(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _campoSoloLectura({
    required String label,
    required IconData icono,
    required String valor,
  }) {
    return TextFormField(
      initialValue: valor,
      enabled: false,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icono, color: Colors.pinkAccent),
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _botonGuardar() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _guardando ? null : _guardarDatos,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFE53935),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 3,
        ),
        child: _guardando
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Text(
                "Guardar y continuar",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }
}
