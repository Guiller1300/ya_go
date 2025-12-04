import 'package:flutter/material.dart';

class FaqConductorPantalla extends StatefulWidget {
  const FaqConductorPantalla({super.key});

  @override
  State<FaqConductorPantalla> createState() => _FaqConductorPantallaState();
}

class _FaqConductorPantallaState extends State<FaqConductorPantalla> {
  int? _expandedIndex;

  final List<Map<String, String>> _faqs = [
    {
      'pregunta': '¿Cómo aceptar un viaje?',
      'respuesta':
          'Para aceptar un viaje:\n\n1. Asegúrate de estar en modo "En línea"\n2. Cuando recibas una solicitud, verás:\n   • Ubicación de recogida del pasajero\n   • Destino del viaje\n   • Distancia aproximada\n   • Tarifa estimada\n3. Toca "Aceptar viaje" si deseas tomarlo\n4. Tienes un tiempo limitado para aceptar antes que se ofrezca a otro conductor\n\nUna vez aceptado, dirígete a la ubicación del pasajero.',
    },
    {
      'pregunta': '¿Cómo activar/desactivar mi disponibilidad?',
      'respuesta':
          'Para cambiar tu estado:\n\n1. En la pantalla principal, busca el botón de estado\n2. Toca para cambiar entre:\n   • "En línea" - Recibirás solicitudes de viaje\n   • "Fuera de línea" - No recibirás solicitudes\n\nCuando estés fuera de línea, no se te asignarán nuevos viajes, pero puedes completar los viajes en curso.',
    },
    {
      'pregunta': '¿Cómo cancelar un viaje aceptado?',
      'respuesta':
          'Si necesitas cancelar un viaje:\n\n1. Desde la pantalla de viaje activo, toca "Cancelar viaje"\n2. Selecciona el motivo de cancelación\n3. Confirma la cancelación\n\nImportante:\n• Evita cancelar viajes frecuentemente, ya que afecta tu calificación\n• Si cancelas después de llegar al punto de recogida, puede afectar tu reputación\n• En caso de emergencia, cancela y contacta a soporte',
    },
    {
      'pregunta': '¿Cómo se calculan mis ganancias?',
      'respuesta':
          'Tus ganancias se calculan así:\n\n• Tarifa base del viaje\n• Menos la comisión de la plataforma (se especifica en tu contrato)\n• Propinas (si las hay) son 100% para ti\n\nPuedes ver:\n• Ganancias por viaje en el historial\n• Resumen semanal y mensual en "Mis Viajes"\n• Detalles de cada cobro\n\nLos pagos se procesan según el acuerdo establecido.',
    },
    {
      'pregunta': '¿Cómo finalizar un viaje?',
      'respuesta':
          'Para completar un viaje:\n\n1. Llega al destino marcado en el mapa\n2. Verifica que el pasajero haya descendido\n3. Toca "Finalizar viaje"\n4. Confirma el método de pago (efectivo u otro)\n5. Espera la calificación del pasajero (opcional)\n6. Califica al pasajero\n\nUna vez finalizado, estarás disponible para recibir nuevas solicitudes si estás en línea.',
    },
    {
      'pregunta': '¿Qué hago si el pasajero no aparece?',
      'respuesta':
          'Si el pasajero no llega al punto de recogida:\n\n1. Espera en el lugar indicado\n2. Contacta al pasajero a través de la app\n3. Espera el tiempo de espera gratuito (generalmente 5 minutos)\n4. Si no aparece, puedes:\n   • Cancelar el viaje con motivo "Pasajero no se presentó"\n   • Esto puede generar una tarifa de cancelación a favor tuyo\n\nDocumenta si el pasajero te pidió esperar más tiempo.',
    },
    {
      'pregunta': '¿Cómo mejorar mi calificación?',
      'respuesta':
          'Para mantener una buena calificación:\n\n• Sé puntual en recoger a los pasajeros\n• Mantén tu vehículo limpio y en buen estado\n• Conduce de forma segura y respeta las normas de tránsito\n• Sé amable y profesional\n• Usa la ruta sugerida por la app (o la que el pasajero prefiera)\n• Evita cancelaciones innecesarias\n• Mantén tu información de perfil actualizada\n\nUna buena calificación te dará prioridad en la asignación de viajes.',
    },
    {
      'pregunta': '¿Puedo rechazar viajes?',
      'respuesta':
          'Sí, puedes rechazar viajes, pero considera:\n\n• Rechazar muchos viajes puede afectar tu tasa de aceptación\n• Una baja tasa de aceptación puede reducir las solicitudes que recibes\n• Es mejor ponerte "Fuera de línea" si no quieres recibir solicitudes\n\nRechaza solo cuando sea necesario (distancia muy larga, zona no deseada, etc.).',
    },
    {
      'pregunta': '¿Qué hago en caso de accidente?',
      'respuesta':
          'En caso de accidente:\n\n1. Prioriza la seguridad de todos\n2. Llama a emergencias si hay heridos (118)\n3. Reporta el incidente inmediatamente en la app\n4. Toma fotos del lugar y los vehículos involucrados\n5. Contacta a soporte de YA!GO lo antes posible\n6. No abandones el lugar sin reportar\n\nYA!GO cuenta con seguros y soporte para estos casos.',
    },
    {
      'pregunta': '¿Cómo actualizar mis datos de vehículo?',
      'respuesta':
          'Para actualizar información del vehículo:\n\n1. Ve al menú y selecciona "Mi Perfil"\n2. Busca la sección "Información del Vehículo"\n3. Actualiza:\n   • Placa\n   • Modelo y marca\n   • Color\n   • Año\n   • Foto del vehículo\n4. Los cambios pueden requerir verificación por parte de YA!GO\n\nMantén esta información actualizada para la seguridad de los pasajeros.',
    },
    {
      'pregunta': '¿Cómo maximizar mis ganancias?',
      'respuesta':
          'Consejos para aumentar tus ingresos:\n\n• Trabaja en horas pico (mañanas 7-9am, tardes 5-7pm)\n• Mantente en zonas de alta demanda\n• Mantén una calificación alta (recibirás más viajes)\n• Evita cancelaciones\n• Sé eficiente en tus rutas\n• Ofrece un servicio excelente para posibles propinas\n• Mantén tu disponibilidad constante\n\nRevisa tus estadísticas semanales para identificar patrones.',
    },
    {
      'pregunta': '¿Qué documentos necesito tener vigentes?',
      'respuesta':
          'Documentos requeridos:\n\n• Licencia de conducir vigente\n• Tarjeta de circulación del vehículo\n• SOAT o seguro obligatorio\n• Certificado de antecedentes penales\n• Identificación personal\n• Documentos del vehículo a tu nombre o carta de autorización\n\nYA!GO puede solicitar actualización periódica de documentos. Mantén copias digitales en la app.',
    },
    {
      'pregunta': '¿Puedo contactar al pasajero?',
      'respuesta':
          'Sí, puedes contactar al pasajero:\n\n• A través del botón de llamada en la app\n• La llamada es anónima (no se comparte tu número real)\n• Usa esta función para:\n  - Confirmar ubicación de recogida\n  - Avisar que ya llegaste\n  - Coordinar detalles del viaje\n\nEvita solicitar información personal o de contacto fuera de la app.',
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
              colors: [Color(0xFF4A00E0), Color(0xFF8E2DE2)],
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
                colors: [Color(0xFF4A00E0), Color(0xFF8E2DE2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6200EA).withOpacity(0.3),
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
                  'Centro de Ayuda para Conductores',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Respuestas rápidas para conductores YA!GO',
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
                              ? const Color(0xFF6200EA)
                              : const Color(0xFFF0F0FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.question_answer_rounded,
                          color: isExpanded
                              ? Colors.white
                              : const Color(0xFF6200EA),
                          size: 22,
                        ),
                      ),
                      title: Text(
                        faq['pregunta']!,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isExpanded
                              ? const Color(0xFF6200EA)
                              : Colors.black87,
                        ),
                      ),
                      trailing: Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: const Color(0xFF6200EA),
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
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFF8FA),
                            borderRadius: BorderRadius.only(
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
                  '¿Necesitas más ayuda?',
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
                        title: const Text('Soporte para Conductores'),
                        content: const Text(
                          'Correo: soporte-conductores@yago.com\nTeléfono: +505 1234-5678\nHorario: 24/7\n\nCentro de ayuda para conductores disponible en la app.',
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
                    backgroundColor: const Color(0xFF6200EA),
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
