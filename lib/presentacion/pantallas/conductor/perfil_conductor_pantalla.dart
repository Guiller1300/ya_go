import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../proveedores/usuario_proveedor.dart';
import '../../../servicios/api_autenticacion.dart';
import '../../../modelos/usuario.dart';

class PerfilConductorPantalla extends ConsumerStatefulWidget {
  const PerfilConductorPantalla({super.key});

  @override
  ConsumerState<PerfilConductorPantalla> createState() =>
      _PerfilConductorPantallaState();
}

class _PerfilConductorPantallaState
    extends ConsumerState<PerfilConductorPantalla> {
  bool _subiendoFoto = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> _cambiarFotoPerfil() async {
    // Mostrar diálogo para elegir entre cámara o galería
    final ImageSource? source = await showDialog<ImageSource>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: const Text(
            'Seleccionar foto',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFFE91E63)),
                title: const Text('Tomar foto'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library,
                  color: Color(0xFFE91E63),
                ),
                title: const Text('Galería'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        );
      },
    );

    if (source == null) return;

    try {
      final XFile? imagen = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 800,
      );

      if (imagen == null) return;

      setState(() => _subiendoFoto = true);

      final usuario = ref.read(usuarioProveedor);
      if (usuario == null) return;

      final nuevaFotoUrl = await ApiAutenticacion.subirFotoPerfil(
        usuario.id,
        imagen.path,
      );

      if (nuevaFotoUrl != null) {
        // Actualizar estado local
        final usuarioActualizado = usuario.copyWith(fotoUrl: nuevaFotoUrl);
        ref
            .read(usuarioProveedor.notifier)
            .establecerUsuario(usuarioActualizado);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Foto de perfil actualizada'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Error al subir la foto'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _subiendoFoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(usuarioProveedor);

    if (usuario == null) {
      return const Scaffold(body: Center(child: Text('No hay sesión activa')));
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Mi Perfil',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFF6C6C), Color(0xFFE91E63)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // 📸 FOTO DE PERFIL
            Center(
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE91E63).withOpacity(0.3),
                          blurRadius: 15,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 70,
                      backgroundColor: Colors.grey.shade200,
                      backgroundImage: usuario.fotoUrl != null
                          ? NetworkImage(usuario.fotoUrl!)
                          : const AssetImage('assets/images/perfil.png')
                                as ImageProvider,
                      child: _subiendoFoto
                          ? const CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFFE91E63),
                              ),
                            )
                          : null,
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Material(
                      color: const Color(0xFFE91E63),
                      shape: const CircleBorder(),
                      elevation: 6,
                      child: InkWell(
                        onTap: _subiendoFoto ? null : _cambiarFotoPerfil,
                        customBorder: const CircleBorder(),
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // 📝 INFORMACIÓN DEL USUARIO
            _buildInfoCard(usuario),

            const SizedBox(height: 30),

            // 📊 ESTADÍSTICAS
            _buildStatsCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(Usuario usuario) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildInfoRow(
            Icons.person,
            'Nombre',
            '${usuario.nombre ?? ''} ${usuario.apellido ?? ''}',
          ),
          const Divider(height: 30),
          _buildInfoRow(Icons.email, 'Correo', usuario.email),
          const Divider(height: 30),
          _buildInfoRow(
            Icons.phone,
            'Teléfono',
            usuario.telefono ?? 'No registrado',
          ),
          const Divider(height: 30),
          _buildInfoRow(Icons.badge, 'Rol', usuario.roles.join(', ')),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFF6C6C), Color(0xFFE91E63)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsCard() {
    final usuario = ref.watch(usuarioProveedor);
    if (usuario == null) return const SizedBox.shrink();

    return FutureBuilder<Map<String, dynamic>?>(
      future: ApiAutenticacion.obtenerEstadisticasConductor(usuario.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6C6C), Color(0xFFE91E63)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          );
        }

        final stats = snapshot.data;
        final calificacion = stats?['calificacion']?.toString() ?? '0.0';
        final totalViajes = stats?['totalViajes']?.toString() ?? '0';
        final antiguedad = stats?['antiguedad'] ?? '0 anos';

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFF6C6C), Color(0xFFE91E63)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFE91E63).withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(calificacion, 'Calificacion', Icons.star),
              Container(width: 1, height: 40, color: Colors.white30),
              _buildStatItem('$totalViajes+', 'Viajes', Icons.directions_car),
              Container(width: 1, height: 40, color: Colors.white30),
              _buildStatItem(antiguedad, 'Antiguedad', Icons.verified),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatItem(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}
