import 'package:flutter_dotenv/flutter_dotenv.dart';

// Configuración de la aplicación usando variables de entorno
class AppConfig {
  static String get apiBaseUrl => dotenv.env['API_BASE_URL'] ?? '';
  static String get googleMapsApiKey => dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
  static int get requestTimeout =>
      int.tryParse(dotenv.env['REQUEST_TIMEOUT'] ?? '30') ?? 30;
  static String get environment => dotenv.env['ENVIRONMENT'] ?? 'development';
  static String get googleClientId => dotenv.env['GOOGLE_CLIENT_ID'] ?? '';
}
