import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../proveedores/autenticacion_proveedor.dart';
import '../../../proveedores/usuario_proveedor.dart';

class LoginPantalla extends ConsumerWidget {
  const LoginPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final correoController = TextEditingController();
    final contrasenaController = TextEditingController();

    return Scaffold(
      backgroundColor: const Color(0xFFFDFBFF),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 80),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Título
            const Text(
              '¡Bienvenido a YA!GO3',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.deepOrange,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Inicia sesión con tu cuenta',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 40),

            // Campo Correo
            TextField(
              controller: correoController,
              decoration: InputDecoration(
                labelText: 'Correo electrónico',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 20),

            // Campo Contraseña
            TextField(
              controller: contrasenaController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Contraseña',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                prefixIcon: const Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 30),

            // Botón Ingresar
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.login),
                label: const Text('Ingresar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFD3C4A), // rojo/rosado
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  textStyle: const TextStyle(fontSize: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  // 1. Intentar iniciar sesión (esto actualiza el estado)
                  ref.read(autenticacionProveedor.notifier).iniciarSesion(
                        correoController.text,
                        contrasenaController.text,
                      );

                  // 2. Leer el valor actual del estado
                  final autenticado = ref.read(autenticacionProveedor);

                  // 3. Verificar y actuar
                  if (autenticado) {
                    ref
                        .read(usuarioProveedor.notifier)
                        .establecerUsuario('Admin YA!GO3', correoController.text);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Inicio de sesión exitoso')),
                    );

                    context.go('/inicio');
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Credenciales incorrectas')),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 10),

            // Botón registro
            TextButton(
              onPressed: () {
                context.push('/registro');
              },
              child: const Text(
                '¿No tienes cuenta? Crear una cuenta',
                style: TextStyle(color: Colors.deepOrange),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
