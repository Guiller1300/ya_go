import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../servicios/api_autenticacion.dart';
import '../../modelos/login_respuesta.dart';

class VerificacionOtpPantalla extends StatefulWidget {
  final String correo;
  final String telefono;

  const VerificacionOtpPantalla({
    super.key,
    required this.correo,
    required this.telefono,
  });

  @override
  State<VerificacionOtpPantalla> createState() =>
      _VerificacionOtpPantallaState();
}

class _VerificacionOtpPantallaState extends State<VerificacionOtpPantalla> {
  final _codigoController = TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    _codigoController.dispose();
    super.dispose();
  }

  Future<void> _verificarCodigo() async {
    final codigo = _codigoController.text.trim();

    if (codigo.isEmpty || codigo.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa el código completo')),
      );
      return;
    }

    setState(() => _cargando = true);

    final LoginRespuesta? respuesta = await ApiAutenticacion.verificarOtp(
      widget.correo,
      widget.telefono,
      codigo,
    );

    setState(() => _cargando = false);

    if (respuesta != null) {
      // Guardar token y datos del usuario localmente
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', respuesta.token);
      await prefs.setString('usuarioEmail', respuesta.usuario.email);
      await prefs.setString('usuarioRol', respuesta.usuario.roles.join(','));

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('✅ Verificación exitosa')));

      // Redirigir a pantalla principal
      context.go('/inicio');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Código incorrecto o expirado')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        title: const Text('Verificar código'),
      ),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 40),
            const Text(
              "Introduce el código enviado a tu correo",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              widget.correo,
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),

            // Campo de código OTP
            TextField(
              controller: _codigoController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 6,
              decoration: InputDecoration(
                counterText: '',
                hintText: '••••••',
                hintStyle: const TextStyle(
                  fontSize: 28,
                  letterSpacing: 10,
                  color: Colors.black26,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: const BorderSide(
                    color: Colors.redAccent,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              style: const TextStyle(
                fontSize: 28,
                letterSpacing: 8,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 30),

            // Botón de verificar
            SizedBox(
              width: ancho,
              height: 55,
              child: ElevatedButton(
                onPressed: _cargando ? null : _verificarCodigo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _cargando
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Verificar código',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // Reenviar código
            TextButton(
              onPressed: _cargando
                  ? null
                  : () {
                      context.go('/telefono');
                    },
              child: const Text(
                "Reenviar código",
                style: TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
