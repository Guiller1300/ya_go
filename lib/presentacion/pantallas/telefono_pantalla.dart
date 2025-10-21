import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../servicios/api_autenticacion.dart';
import '../../modelos/otp_solicitud.dart';

class TelefonoPantalla extends StatefulWidget {
  const TelefonoPantalla({super.key});

  @override
  State<TelefonoPantalla> createState() => _TelefonoPantallaState();
}

class _TelefonoPantallaState extends State<TelefonoPantalla> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _telefonoController = TextEditingController();
  bool _cargando = false;

  Future<void> _enviarCodigo() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _cargando = true);

    final solicitud = OtpSolicitud(telefono: _telefonoController.text);
    final exito = await ApiAutenticacion.enviarOtp(solicitud);

    setState(() => _cargando = false);

    if (exito) {
      context.push('/verificar-codigo', extra: _telefonoController.text);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo enviar el código')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ingresar con teléfono')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const Text('Ingresa tu número de teléfono'),
              const SizedBox(height: 20),
              TextFormField(
                controller: _telefonoController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Teléfono',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty || value.length < 8) {
                    return 'Número no válido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _cargando ? null : _enviarCodigo,
                child: _cargando
                    ? const CircularProgressIndicator()
                    : const Text('Enviar código'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
