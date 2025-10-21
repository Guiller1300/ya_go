import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../servicios/api_autenticacion.dart';
import '../../modelos/verificacion_otp.dart';
import '../../proveedores/usuario_proveedor.dart';
import '../../modelos/usuario.dart';

class VerificacionOtpPantalla extends ConsumerStatefulWidget {
  final String telefono;

  const VerificacionOtpPantalla({super.key, required this.telefono});

  @override
  ConsumerState<VerificacionOtpPantalla> createState() =>
      _VerificacionOtpPantallaState();
}

class _VerificacionOtpPantallaState
    extends ConsumerState<VerificacionOtpPantalla> {
  final _codigoController = TextEditingController();
  bool _cargando = false;

  Future<void> _verificarCodigo() async {
    final codigo = _codigoController.text.trim();

    if (codigo.length != 6) {
      _mostrarError('El código debe tener 6 dígitos.');
      return;
    }

    setState(() => _cargando = true);

    try {
      // Llamada al backend
      final respuesta = await ApiAutenticacion.verificarOtp(
        VerificacionOtpDto(telefono: widget.telefono, codigo: codigo),
      );

      if (respuesta != null && respuesta['usuario'] != null) {
        final datos = respuesta['usuario'];

        final usuario = Usuario(
          nombre: '${datos['nombre']} ${datos['apellido']}',
          correo: datos['email'] ?? '',
        );

        // Guardar en el proveedor global
        ref.read(usuarioProveedor.notifier).establecerUsuario(usuario);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Inicio de sesión exitoso')),
          );

          context.go('/inicio');
        }
      } else {
        _mostrarError('Código incorrecto o expirado');
      }
    } catch (e) {
      _mostrarError('Error de conexión o servidor');
    } finally {
      setState(() => _cargando = false);
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verificación OTP')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              'Hemos enviado un código a: ${widget.telefono}',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _codigoController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Código de 6 dígitos',
                prefixIcon: Icon(Icons.lock_outline),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _cargando ? null : _verificarCodigo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFD3C4A),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  textStyle: const TextStyle(fontSize: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _cargando
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Verificar código'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
