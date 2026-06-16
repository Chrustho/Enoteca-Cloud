// URL del backend ottenuto al momento del run con --dart-define=API_BASE_URL=
// Di default punta al backend locale
class Ambiente {
  static const String urlBaseApi = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );
}
