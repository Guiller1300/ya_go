import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';

import '../../../modelos/calificacion_model.dart';
import '../../../servicios/api_viajes.dart';

class CalificacionPantalla extends StatefulWidget {
  final int idViaje;
  final String nombreConductor;

  const CalificacionPantalla({
    super.key,
    required this.idViaje,
    required this.nombreConductor,
  });

  @override
  State<CalificacionPantalla> createState() => _CalificacionPantallaState();
}

class _CalificacionPantallaState extends State<CalificacionPantalla> {
  int _puntuacion = 0;
  final TextEditingController _comentarioController = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _comentarioController.dispose();
    super.dispose();
  }

  Future<void> _enviarCalificacion() async {
    if (_puntuacion == 0) {
      if (!mounted) return;
      try {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Por favor selecciona una calificación'),
            backgroundColor: Colors.orange,
          ),
        );
      } catch (e) {
        // Ignore if context is invalid
      }
      return;
    }

    if (!mounted) return;
    setState(() => _enviando = true);

    try {
      final calificacion = Calificacion(
        idViaje: widget.idViaje,
        puntuacion: _puntuacion,
        comentario: _comentarioController.text.isEmpty
            ? null
            : _comentarioController.text,
      );

      final resultado = await ApiViajes.calificarViaje(calificacion);

      if (!mounted) return;

      if (resultado['exito'] == true) {
        try {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Gracias por tu calificación!'),
              backgroundColor: Colors.green,
            ),
          );
        } catch (e) {
          // Ignore if context is invalid
        }
        context.go('/inicio');
      } else {
        try {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                resultado['mensaje'] ?? 'Error al enviar calificación',
              ),
              backgroundColor: Colors.red,
            ),
          );
        } catch (e) {
          // Ignore if context is invalid
        }
        setState(() => _enviando = false);
      }
    } catch (e) {
      if (!mounted) return;
      Logger().e(
        'Error al enviar calificación Error al enviar calificación: $e',
      );
      try {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      } catch (e) {
        // Ignore if context is invalid
      }

      setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => context.go('/inicio'),
        ),
        title: const Text(
          'Calificar viaje',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),

            // Icono de conductor
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.person,
                size: 80,
                color: Colors.redAccent,
              ),
            ),

            const SizedBox(height: 24),

            // Título
            const Text(
              '¿Cómo estuvo tu viaje?',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            // Nombre del conductor
            Text(
              'Conductor: ${widget.nombreConductor}',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),

            const SizedBox(height: 32),

            // Estrellas de calificación
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final estrella = index + 1;
                  return GestureDetector(
                    onTap: () => setState(() => _puntuacion = estrella),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        _puntuacion >= estrella
                            ? Icons.star
                            : Icons.star_border,
                        color: _puntuacion >= estrella
                            ? Colors.amber
                            : Colors.grey.shade400,
                        size: 48,
                      ),
                    ),
                  );
                }),
              ),
            ),

            if (_puntuacion > 0) ...[
              const SizedBox(height: 16),
              Text(
                _obtenerTextoCalificacion(_puntuacion),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _obtenerColorCalificacion(_puntuacion),
                ),
              ),
            ],

            const SizedBox(height: 32),

            // Campo de comentario
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Comentario (opcional)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _comentarioController,
                    maxLines: 4,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText: 'Cuéntanos sobre tu experiencia...',
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Colors.redAccent,
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Botón enviar
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _enviando ? null : _enviarCalificacion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 4,
                ),
                child: _enviando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Text(
                        'Enviar calificación',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 16),

            // Botón omitir
            TextButton(
              onPressed: () => context.go('/inicio'),
              child: const Text(
                'Omitir por ahora',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _obtenerTextoCalificacion(int puntuacion) {
    switch (puntuacion) {
      case 1:
        return 'Muy malo';
      case 2:
        return 'Malo';
      case 3:
        return 'Regular';
      case 4:
        return 'Bueno';
      case 5:
        return 'Excelente';
      default:
        return '';
    }
  }

  Color _obtenerColorCalificacion(int puntuacion) {
    if (puntuacion <= 2) return Colors.red;
    if (puntuacion == 3) return Colors.orange;
    return Colors.green;
  }
}
