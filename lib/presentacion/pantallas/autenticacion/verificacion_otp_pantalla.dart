import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import '../../../servicios/api_autenticacion.dart';
import '../../../servicios/sesion_servicio.dart';
import '../../../proveedores/usuario_proveedor.dart';

// Utilidad para determinar ruta de inicio
String determinarRutaInicio(List<String> roles) {
  if (roles.contains('Conductor')) {
    return '/conductor/inicio';
  }
  return '/inicio';
}

class VerificacionOtpPantalla extends ConsumerStatefulWidget {
  final String correo;
  final String telefono;

  const VerificacionOtpPantalla({
    super.key,
    required this.correo,
    required this.telefono,
  });

  static final Logger _logger = Logger();

  @override
  ConsumerState<VerificacionOtpPantalla> createState() =>
      _VerificacionOtpPantallaState();
}

class _VerificacionOtpPantallaState
    extends ConsumerState<VerificacionOtpPantalla> {
  final _codigoController = TextEditingController();
  final _nombreController = TextEditingController();
  final _apellidoController = TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    _codigoController.dispose();
    _nombreController.dispose();
    _apellidoController.dispose();
    super.dispose();
  }

  Future<void> _verificarCodigo() async {
    final codigo = _codigoController.text.trim();
    final nombre = _nombreController.text.trim();
    final apellido = _apellidoController.text.trim();

    if (codigo.isEmpty || codigo.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa el código completo')),
      );
      return;
    }

    setState(() => _cargando = true);

    // ✅ Enviar también nombre y apellido al backend
    final respuesta = await ApiAutenticacion.verificarOtp(
      widget.correo,
      widget.telefono,
      codigo,
      nombre: nombre,
      apellido: apellido,
    );

    setState(() => _cargando = false);

    if (respuesta != null) {
      // ✅ Guardar sesión completa con datos actualizados
      final roles = respuesta.usuario.roles;
      VerificacionOtpPantalla._logger.i(
        'Login exitoso - Roles del usuario: $roles',
      );

      await SesionServicio.guardarSesion(
        token: respuesta.token,
        email: respuesta.usuario.email,
        rol: (roles.isNotEmpty) ? roles.first : 'Cliente',
        userId: respuesta.usuario.id,
        nombre: respuesta.usuario.nombre ?? nombre,
        apellido: respuesta.usuario.apellido ?? apellido,
        telefono: respuesta.usuario.telefono ?? widget.telefono,
        fotoUrl: respuesta.usuario.fotoUrl,
      );

      // ✅ Actualizar Provider global (para que el menú muestre nombre/apellido)
      ref
          .read(usuarioProveedor.notifier)
          .establecerUsuario(
            respuesta.usuario.copyWith(
              nombre: nombre,
              apellido: apellido,
              telefono: widget.telefono,
            ),
            token: respuesta.token,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Verificación exitosa'),
          backgroundColor: Colors.green,
        ),
      );

      // Determinar ruta según rol
      final rutaInicio = determinarRutaInicio(respuesta.usuario.roles);
      context.go(rutaInicio);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Código incorrecto o expirado'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return WillPopScope(
      onWillPop: () async {
        context.go('/inicio_sesion');
        return false;
      },
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFFF0F3), Color(0xFFFFE2E9)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => context.go('/inicio_sesion'),
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.black87,
                        ),
                        tooltip: 'Regresar',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Hero(
                      tag: 'logo_yago',
                      child: Image.asset(
                        'assets/images/logotipo.png',
                        width: size.width * 0.45,
                      ),
                    ),
                    const SizedBox(height: 25),
                    const Text(
                      'Verificación de identidad',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        letterSpacing: 0.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Hemos enviado un código al correo:',
                      style: TextStyle(color: Colors.grey[700]),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      widget.correo,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 30),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          TextField(
                            controller: _nombreController,
                            decoration: InputDecoration(
                              labelText: 'Nombre',
                              prefixIcon: const Icon(
                                Icons.person_outline,
                                color: Color(0xFFFF3366),
                              ),
                              filled: true,
                              fillColor: Colors.grey[50],
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              focusedBorder: const OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: Color(0xFFFF3366),
                                  width: 1.8,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 15),
                          TextField(
                            controller: _apellidoController,
                            decoration: InputDecoration(
                              labelText: 'Apellido',
                              prefixIcon: const Icon(
                                Icons.person_outline,
                                color: Color(0xFFFF3366),
                              ),
                              filled: true,
                              fillColor: Colors.grey[50],
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              focusedBorder: const OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: Color(0xFFFF3366),
                                  width: 1.8,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 25),
                          Container(
                            width: size.width * 0.6,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFFF3366),
                                width: 1.8,
                              ),
                            ),
                            child: TextField(
                              controller: _codigoController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              maxLength: 6,
                              style: const TextStyle(
                                fontSize: 28,
                                letterSpacing: 10,
                                color: Colors.black87,
                                fontWeight: FontWeight.bold,
                              ),
                              decoration: const InputDecoration(
                                counterText: '',
                                hintText: '\u2022\u2022\u2022\u2022\u2022\u2022',
                                hintStyle: TextStyle(
                                  fontSize: 28,
                                  letterSpacing: 10,
                                  color: Colors.black26,
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 30),
                          SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: ElevatedButton(
                              onPressed: _cargando ? null : _verificarCodigo,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFF3366),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 5,
                              ),
                              child: _cargando
                                  ? const CircularProgressIndicator(
                                      color: Colors.white,
                                    )
                                  : const Text(
                                      'Verificar código',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                    TextButton(
                      onPressed: _cargando
                          ? null
                          : () {
                              context.go('/telefono');
                            },
                      child: const Text(
                        '¿No recibiste el código? Reenviar',
                        style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.w500,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    const Text(
                      'YA!GO 2025 - Todos los derechos reservados',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
