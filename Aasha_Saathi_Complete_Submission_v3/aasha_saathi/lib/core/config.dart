/// Build-time configuration, passed with --dart-define. Everything is optional.
/// These values ship inside the app, so they must never hold provider keys.
class AppConfig {
  static const backendUrl = String.fromEnvironment('BACKEND_URL');

  /// Optional shared token for a private pilot backend. Not a real secret:
  /// anyone with the app can read it.
  static const backendToken = String.fromEnvironment('BACKEND_TOKEN');

  static bool get hasBackend => backendUrl.isNotEmpty;

  static Uri endpoint(String path) =>
      Uri.parse('${backendUrl.replaceAll(RegExp(r'/+$'), '')}$path');

  static Map<String, String> get headers => {
    if (backendToken.isNotEmpty) 'Authorization': 'Bearer $backendToken',
  };
}
