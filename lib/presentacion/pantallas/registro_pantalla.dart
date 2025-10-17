import 'package:flutter/material.dart';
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
  
}

