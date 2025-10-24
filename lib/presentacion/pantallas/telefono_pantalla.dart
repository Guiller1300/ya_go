import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../servicios/api_autenticacion.dart';

class TelefonoPantalla extends StatefulWidget {
  const TelefonoPantalla({super.key});

  @override
  State<TelefonoPantalla> createState() => _TelefonoPantallaState();
}

class _TelefonoPantallaState extends State<TelefonoPantalla> {
  final _formKey = GlobalKey<FormState>();
  final _correoController = TextEditingController();
  final _telefonoController = TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    _correoController.dispose();
    _telefonoController.dispose();
    super.dispose();
  }

  Future<void> _enviarCodigo() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _cargando = true);

    final correo = _correoController.text.trim();
    final telefono = _telefonoController.text.trim();

    final ok = await ApiAutenticacion.enviarOtpPorCorreo(correo, telefono);

    setState(() => _cargando = false);

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Código enviado al correo')),
      );

      context.push(
        '/verificar_otp',
        extra: {'correo': correo, 'telefono': telefono},
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Error al enviar el código')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: const Text('Verificación'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Introduce tu correo y teléfono",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Te enviaremos un código para verificar tu identidad.",
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 30),

              // Campo correo
              TextFormField(
                controller: _correoController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Ingresa tu correo';
                  if (!v.contains('@')) return 'Correo inválido';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Campo teléfono
              TextFormField(
                controller: _telefonoController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Número de teléfono',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone_android),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Ingresa tu teléfono';
                  if (v.length < 8) return 'Número inválido';
                  return null;
                },
              ),
              const SizedBox(height: 30),

              // Botón enviar
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _cargando ? null : _enviarCodigo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _cargando
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Enviar código',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
