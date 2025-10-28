import 'package:flutter/material.dart';
import '../../servicios/sesion_servicio.dart';

class CerrarSesionPantalla extends StatelessWidget {
  const CerrarSesionPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prueba de Cerrar Sesión'),
        backgroundColor: Colors.pinkAccent,
      ),
      body: Center(
        child: ElevatedButton.icon(
          icon: const Icon(Icons.logout),
          label: const Text('Cerrar sesión', style: TextStyle(fontSize: 18)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
          onPressed: () => SesionServicio.cerrarSesion(context),
        ),
      ),
    );
  }
}
