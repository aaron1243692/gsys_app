class ApiConfig {
  static const _configured = String.fromEnvironment('GSYS_API_BASE_URL');
  static String get baseUrl => (_configured.trim().isEmpty
          ? 'http://172.20.10.2:8000/api'
          : _configured.trim())
      .replaceFirst(RegExp(r'/+$'), '');
}
