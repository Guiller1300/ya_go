import 'package:flutter/material.dart';

class NavbarSuperior extends StatelessWidget {
  final VoidCallback onMenuPressed;
  final VoidCallback onSettingsPressed;
  final bool mostrarEstado;
  final bool disponible;
  final VoidCallback? onToggleDisponibilidad;
  final String? titulo;

  const NavbarSuperior({
    super.key,
    required this.onMenuPressed,
    required this.onSettingsPressed,
    this.mostrarEstado = true,
    this.disponible = true,
    this.onToggleDisponibilidad,
    this.titulo,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      color: Colors.white,
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Botón de menú hamburguesa
              IconButton(
                icon: const Icon(Icons.menu, color: Colors.black87),
                onPressed: onMenuPressed,
              ),

              // Centro: Estado o Título personalizado
              mostrarEstado
                  ? ElevatedButton(
                      onPressed: onToggleDisponibilidad,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            disponible ? Colors.green : const Color(0xffE84E4E),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: Text(
                        disponible ? 'Disponible' : 'Ocupado',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : Text(
                      titulo ?? '',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),

              // Botón de configuración
              IconButton(
                icon: const Icon(Icons.settings, color: Colors.black54),
                onPressed: onSettingsPressed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
