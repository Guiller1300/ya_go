import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../modelos/registro_solicitud.dart';
import '../../servicios/api_autenticacion.dart';

class RegistroPantalla extends StatefulWidget {
  const RegistroPantalla({super.key});

  @override
  State<RegistroPantalla> createState() => _RegistroPantallaState();
}

class _RegistroPantallaState extends State<RegistroPantalla> {
  final nombreController = TextEditingController();
  final apellidoController = TextEditingController();
  final usuarioController = TextEditingController();
  final telefonoController = TextEditingController();
  final correoController = TextEditingController();
  final contrasenaController = TextEditingController();
  final confirmarContrasenaController = TextEditingController();

  bool _cargando = false;

  Future<void> _registrar() async {
    final nombre = nombreController.text.trim();
    final apellido = apellidoController.text.trim();
    final usuario = usuarioController.text.trim();
    final telefono = telefonoController.text.trim();
    final correo = correoController.text.trim();
    final contrasena = contrasenaController.text.trim();
    final confirmar = confirmarContrasenaController.text.trim();

    // 🟡 Validaciones básicas
    if (nombre.isEmpty ||
        apellido.isEmpty ||
        usuario.isEmpty ||
        correo.isEmpty ||
        contrasena.isEmpty ||
        confirmar.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Completa todos los campos')),
      );
      return;
    }

    // ❌ Si las contraseñas no coinciden
    if (contrasena != confirmar) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Las contraseñas no coinciden')),
      );
      return;
    }

    setState(() => _cargando = true);

    // 🧩 Crear solicitud
    final solicitud = RegistroSolicitud(
      nombre: nombre,
      apellido: apellido,
      nombreUsuario: usuario,
      telefono: telefono,
      correo: correo,
      contrasena: contrasena,
      confirmarContrasena: confirmar, // ✅ agregado
    );

    try {
      final respuesta = await ApiAutenticacion.registrarUsuario(solicitud);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registro exitoso: ${respuesta.mensaje}')),
        );
        context.go('/login');
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al registrar: $e')));
    } finally {
      setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registro de Usuario')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            TextField(
              controller: nombreController,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            TextField(
              controller: apellidoController,
              decoration: const InputDecoration(labelText: 'Apellido'),
            ),
            TextField(
              controller: usuarioController,
              decoration: const InputDecoration(labelText: 'Nombre de Usuario'),
            ),
            TextField(
              controller: telefonoController,
              decoration: const InputDecoration(labelText: 'Teléfono'),
              keyboardType: TextInputType.phone,
            ),
            TextField(
              controller: correoController,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            TextField(
              controller: contrasenaController,
              decoration: const InputDecoration(labelText: 'Contraseña'),
              obscureText: true,
            ),
            TextField(
              controller: confirmarContrasenaController,
              decoration: const InputDecoration(
                labelText: 'Confirmar contraseña',
              ),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            _cargando
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _registrar,
                    child: const Text('Registrarse'),
                  ),
            TextButton(
              onPressed: () => context.go('/login'),
              child: const Text('¿Ya tienes cuenta? Inicia sesión'),
            ),
          ],
        ),
      ),
    );
  }
}










/*import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';


class RegistroPantalla extends StatelessWidget {
  const RegistroPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final nombreController = TextEditingController();
    final correoController = TextEditingController();
    final contrasenaController = TextEditingController();

    return Scaffold(
      appBar: AppBar(title: const Text('Registro de Usuario')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            TextField(
              controller: nombreController,
              decoration: const InputDecoration(labelText: 'Nombre completo'),
            ),
            TextField(
              controller: correoController,
              decoration: const InputDecoration(labelText: 'Correo electrónico'),
            ),
            TextField(
              controller: contrasenaController,
              decoration: const InputDecoration(labelText: 'Contraseña'),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Aquí va la lógica para enviar los datos al backend o simular
              },
              child: const Text('Registrarse'),
            ),
           TextButton(
     onPressed: () {
    context.go('/login'); // usa esto si estás usando go_router
  },
  child: const Text('¿Ya tienes cuenta? Inicia sesión'),
),

            
          ],
          
        ),
        
      ),
    );
  }
  
}*/

