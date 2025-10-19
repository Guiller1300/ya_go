import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../modelos/login_solicitud.dart';
import '../../../proveedores/autenticacion_proveedor.dart';
import '../../../proveedores/usuario_proveedor.dart';

class LoginPantalla extends ConsumerStatefulWidget {
  const LoginPantalla({super.key});

  @override
  ConsumerState<LoginPantalla> createState() => _LoginPantallaState();
}

class _LoginPantallaState extends ConsumerState<LoginPantalla> {
  final correoController = TextEditingController();
  final contrasenaController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // Esperar a que el build inicial se complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.listen(autenticacionProveedor, (previous, next) {
        next.whenOrNull(
          data: (loginRespuesta) {
            if (loginRespuesta?.usuario != null) {
              ref
                  .read(usuarioProveedor.notifier)
                  .establecerUsuario(loginRespuesta!.usuario);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Inicio de sesión exitoso')),
              );

              context.go('/inicio');
            }
          },
          error: (error, _) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(error.toString())));
          },
        );
      });
    });
  }

  void _iniciarSesion() {
    final solicitud = LoginSolicitud(
      usuario: correoController.text.trim(),
      contrasena: contrasenaController.text.trim(),
    );
    ref.read(autenticacionProveedor.notifier).iniciarSesion(solicitud);
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(autenticacionProveedor);

    return Scaffold(
      backgroundColor: const Color(0xFFFDFBFF),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 80),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.login),
                label: estado.isLoading
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      )
                    : const Text('Ingresar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFD3C4A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  textStyle: const TextStyle(fontSize: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: estado.isLoading ? null : _iniciarSesion,
              ),
            ),
            const SizedBox(height: 10),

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







/*
DALKY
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
*/