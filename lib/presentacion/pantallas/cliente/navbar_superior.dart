import 'package:flutter/material.dart';

class NavbarSuperior extends StatelessWidget implements PreferredSizeWidget {
  final String titulo;
  final VoidCallback onMenuPressed;

  const NavbarSuperior({
    super.key,
    required this.titulo,
    required this.onMenuPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFFF8C7CC), // rosado suave
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu, color: Colors.black87),
        onPressed: onMenuPressed,
      ),
      title: Text(
        titulo,
        style: const TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.w600,
          fontSize: 18,
        ),
      ),
      centerTitle: true,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
