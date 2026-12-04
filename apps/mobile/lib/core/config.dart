/// Configuración de compilación. Se define con `--dart-define=API_BASE_URL=...`.
///
/// Por defecto apunta al anfitrión desde el emulador de Android (10.0.2.2), donde
/// `make up` publica la API en el puerto 8000.
const String apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000');

const String appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '0.1.0');
