import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../servicios/api_autenticacion.dart';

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
    final alto = MediaQuery.of(context).size.height;
    final ancho = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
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
                const SizedBox(height: 40),

                // Logo animado
                Image.asset('assets/images/logotipo.png', height: alto * 0.18)
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .move(begin: const Offset(0, -20)),

                const SizedBox(height: 25),

                // Título
                const Text(
                  "Verificación de cuenta",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ).animate().fadeIn(duration: 600.ms, delay: 100.ms),

                const SizedBox(height: 10),

                const Text(
                  "Ingresa tu correo y número para recibir el código de verificación.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 15),
                ).animate().fadeIn(duration: 600.ms, delay: 200.ms),

                const SizedBox(height: 40),

                // Campo correo
                TextFormField(
                      controller: _correoController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Correo electrónico',
                        prefixIcon: const Icon(
                          Icons.email_outlined,
                          color: Colors.pinkAccent,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        focusedBorder: const OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Colors.pinkAccent,
                            width: 2,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Ingresa tu correo';
                        if (!v.contains('@')) return 'Correo inválido';
                        return null;
                      },
                    )
                    .animate()
                    .fadeIn(duration: 700.ms, delay: 250.ms)
                    .move(begin: const Offset(0, 10)),

                const SizedBox(height: 20),

                // Campo teléfono con prefijo y bandera
                TextFormField(
                      controller: _telefonoController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Número de teléfono',
                        prefixIcon: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text('🇳🇮', style: TextStyle(fontSize: 22)),
                              SizedBox(width: 6),
                              Text(
                                '+505',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        focusedBorder: const OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Colors.pinkAccent,
                            width: 2,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Ingresa tu número';
                        if (v.length < 8) return 'Número inválido';
                        return null;
                      },
                    )
                    .animate()
                    .fadeIn(duration: 700.ms, delay: 300.ms)
                    .move(begin: const Offset(0, 10)),

                const SizedBox(height: 45),

                // Botón con color fijo
                SizedBox(
                      width: ancho,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _cargando ? null : _enviarCodigo,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(
                            0xFFFF3366,
                          ), // tono rosado rojizo
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 4,
                        ),
                        child: _cargando
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                'Enviar código',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 800.ms, delay: 400.ms)
                    .move(begin: const Offset(0, 15)),

                const SizedBox(height: 25),

                const Text(
                  "Verifica tu correo para obtener el código OTP",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ).animate().fadeIn(duration: 900.ms, delay: 600.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
