import 'package:flutter/material.dart';

class FaqClientePantalla extends StatefulWidget {
  const FaqClientePantalla({super.key});

  @override
  State<FaqClientePantalla> createState() => _FaqClientePantallaState();
}

class _FaqClientePantallaState extends State<FaqClientePantalla> {
  int? _expandedIndex;

  final List<Map<String, String>> _faqs = [
    {
      'pregunta': '¿Cómo solicitar un viaje?',
      'respuesta':
          'Para solicitar un viaje:\n\n1. Abre la app y asegúrate de tener GPS activado\n2. Ingresa tu destino en el buscador\n3. Confirma tu ubicación de recogida en el mapa\n4. Revisa el resumen del viaje y la tarifa estimada\n5. Toca "Solicitar viaje" y espera a que un conductor acepte\n\nRecibirás una notificación cuando un conductor acepte tu solicitud.',
    },
    {
      'pregunta': '¿Cómo puedo ver la ubicación del conductor?',
      'respuesta':
          'Una vez que un conductor acepte tu viaje, podrás:\n\n• Ver su ubicación en tiempo real en el mapa\n• Ver el tiempo estimado de llegada\n• Ver la información del conductor y su vehículo\n• Contactarlo directamente si es necesario\n\nLa ubicación se actualiza automáticamente cada pocos segundos.',
    },
    {
      'pregunta': '¿Cómo cancelar un viaje?',
      'respuesta':
          'Puedes cancelar un viaje desde la pantalla de viaje activo:\n\n1. Toca el botón "Cancelar viaje"\n2. Selecciona el motivo de cancelación\n3. Confirma la cancelación\n\nImportante: Si cancelas después de que el conductor ya esté en camino, puede aplicarse un cargo por cancelación. Te recomendamos cancelar solo cuando sea necesario.',
    },
    {
      'pregunta': '¿Cómo se calcula la tarifa?',
      'respuesta':
          'La tarifa de tu viaje se calcula en base a:\n\n• Distancia del recorrido\n• Tiempo estimado del viaje\n• Demanda en tiempo real (puede aplicar tarifa dinámica en horas pico)\n\nAntes de confirmar tu viaje, podrás ver el costo estimado. El precio final puede variar ligeramente si hay cambios en la ruta.',
    },
    {
      'pregunta': '¿Cómo calificar a un conductor?',
      'respuesta':
          'Al finalizar tu viaje:\n\n1. Se abrirá automáticamente la pantalla de calificación\n2. Selecciona de 1 a 5 estrellas según tu experiencia\n3. Opcionalmente, puedes agregar un comentario\n4. Toca "Enviar calificación"\n\nTu calificación ayuda a mantener la calidad del servicio y es completamente anónima para el conductor.',
    },
    {
      'pregunta': '¿Qué métodos de pago acepta YA!GO?',
      'respuesta':
          'Actualmente aceptamos:\n\n• Efectivo (pago directo al conductor)\n• Próximamente: Tarjetas de crédito/débito\n• Próximamente: Billeteras digitales\n\nAsegúrate de tener el monto exacto o cambio disponible si pagas en efectivo.',
    },
    {
      'pregunta': '¿Qué hago si olvidé algo en el vehículo?',
      'respuesta':
          'Si olvidaste un objeto:\n\n1. Ve a "Mis Viajes" en el menú\n2. Selecciona el viaje donde olvidaste el objeto\n3. Contacta al conductor a través de la opción de soporte\n4. También puedes reportar el objeto perdido en "Soporte"\n\nNuestro equipo te ayudará a coordinar la recuperación de tu objeto.',
    },
    {
      'pregunta': '¿Es seguro viajar con YA!GO?',
      'respuesta':
          'Tu seguridad es nuestra prioridad:\n\n• Todos los conductores están verificados e identificados\n• Puedes compartir tu ubicación en tiempo real con contactos de confianza\n• El viaje queda registrado con GPS\n• Tienes acceso directo a llamada de emergencia (118)\n• Puedes configurar contactos de emergencia en la app\n\nSi experimentas alguna situación incómoda, repórtala de inmediato.',
    },
    {
      'pregunta': '¿Puedo solicitar un viaje para otra persona?',
      'respuesta':
          'Sí, puedes solicitar un viaje para otra persona:\n\n1. Selecciona la ubicación de recogida de la otra persona\n2. Ingresa el destino\n3. Comparte los detalles del viaje con esa persona\n4. Puedes hacer seguimiento del viaje desde tu app\n\nAsegúrate de informar a la persona sobre los detalles del conductor y vehículo.',
    },
    {
      'pregunta': '¿Cómo actualizo mi perfil?',
      'respuesta':
          'Para actualizar tu perfil:\n\n1. Abre el menú lateral\n2. Selecciona "Mi Perfil"\n3. Toca el ícono de editar\n4. Actualiza tu nombre, foto, teléfono u otros datos\n5. Guarda los cambios\n\nTu información personal está protegida y solo se comparte lo necesario con los conductores.',
    },
    {
      'pregunta': '¿Qué hago si la app no encuentra conductores?',
      'respuesta':
          'Si no encuentras conductores disponibles:\n\n• Verifica que tu GPS esté activado\n• Asegúrate de tener conexión a internet\n• Intenta en unos minutos (puede haber alta demanda)\n• Verifica que estés en el área de cobertura de Managua\n\nSi el problema persiste, contacta a soporte.',
    },
    {
      'pregunta': '¿Puedo programar un viaje para más tarde?',
      'respuesta':
          'La función de programación de viajes estará disponible próximamente. Por ahora, solo puedes solicitar viajes inmediatos.\n\nMantente atento a las actualizaciones de la app.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FA),
      appBar: AppBar(
        title: const Text(
          'Preguntas Frecuentes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFF6699), Color(0xFFFF3366)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Header info
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6699), Color(0xFFFF3366)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF3366).withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.help_center_rounded,
                  color: Colors.white,
                  size: 50,
                ),
                const SizedBox(height: 12),
                const Text(
                  '¿Necesitas ayuda?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Encuentra respuestas a las preguntas más comunes',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // FAQ List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _faqs.length,
              itemBuilder: (context, index) {
                final faq = _faqs[index];
                final isExpanded = _expandedIndex == index;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isExpanded
                              ? const Color(0xFFFF3366)
                              : const Color(0xFFFFEEF2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.question_answer_rounded,
                          color: isExpanded
                              ? Colors.white
                              : const Color(0xFFFF3366),
                          size: 22,
                        ),
                      ),
                      title: Text(
                        faq['pregunta']!,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isExpanded
                              ? const Color(0xFFFF3366)
                              : Colors.black87,
                        ),
                      ),
                      trailing: Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: const Color(0xFFFF3366),
                      ),
                      onExpansionChanged: (expanded) {
                        setState(() {
                          _expandedIndex = expanded ? index : null;
                        });
                      },
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF8FA),
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(16),
                              bottomRight: Radius.circular(16),
                            ),
                          ),
                          child: Text(
                            faq['respuesta']!,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.6,
                              color: Colors.grey[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Footer
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  '¿No encontraste lo que buscabas?',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    // Navigate to support - could be implemented later
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        title: const Text('Contactar Soporte'),
                        content: const Text(
                          'Correo: soporte@yago.com\nTeléfono: +505 1234-5678\nHorario: 24/7',
                          style: TextStyle(height: 1.5),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cerrar'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.support_agent_rounded),
                  label: const Text(
                    'Contactar Soporte',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF3366),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
