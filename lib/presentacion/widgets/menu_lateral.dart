import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MenuLateralYAgo extends StatelessWidget {
    final VoidCallback? onItemSelected;
  const MenuLateralYAgo({super.key, this.onItemSelected });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),

            // Foto + nombre
            const CircleAvatar(
              radius: 40,
              backgroundImage: AssetImage('assets/images/carro.png'),
            ),
            const SizedBox(height: 10),

            const Text(
              'David Jose',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star, color: Colors.amber, size: 18),
                Icon(Icons.star, color: Colors.amber, size: 18),
                Icon(Icons.star, color: Colors.amber, size: 18),
                Icon(Icons.star, color: Colors.amber, size: 18),
                Icon(Icons.star_half, color: Colors.amber, size: 18),
                SizedBox(width: 4),
                Text('4.78 (440)', style: TextStyle(color: Colors.grey)),
              ],
            ),

            const Divider(thickness: 1),

            // Menú de navegación
            Expanded(
              child: ListView(
                children: [
                  _buildItem(context, Icons.account_balance_wallet, 'Cartera', () {
                    // GoRouter.of(context).go('/cartera');
                  }),
                  _buildItem(context, Icons.notifications, 'Notificaciones', () {
                    // GoRouter.of(context).go('/notificaciones');
                  }),
                  _buildItem(context, Icons.security, 'Seguridad', () {
                    Navigator.pop(context); // Cierra el Drawer
                    GoRouter.of(context).go('/seguridad');
                    onItemSelected?.call(); // Llama al callback si no es nulo
                  }),
                  _buildItem(context, Icons.settings, 'Configuración', () {
                    // GoRouter.of(context).go('/configuracion');
                  }),
                  _buildItem(context, Icons.help_outline, 'Ayuda', () {
                    // GoRouter.of(context).go('/ayuda');
                  }),
                  _buildItem(context, Icons.support_agent, 'Soporte', () {
                    // GoRouter.of(context).go('/soporte');
                  }),
                  _buildItem(context, Icons.edit_note, 'Registro en línea', () {
                    // GoRouter.of(context).go('/registro');
                  }),
                ],
              ),
            ),

            // Botón "Modo pasajero"
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: ElevatedButton(
                onPressed: () {
                  // Acción de cambiar modo
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 243, 130, 130),
                  minimumSize: const Size.fromHeight(45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Modo pasajero',
                  style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Redes sociales
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.facebook, color: Colors.blue),
                  onPressed: () {},
                ),
                IconButton(
                  icon: const Icon(Icons.camera_alt, color: Colors.pinkAccent),
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  /// ✅ Este método recibe el context ahora
  ListTile _buildItem(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey.shade700),
      title: Text(label, style: const TextStyle(fontSize: 16)),
      onTap: onTap,
    );
  }
}
