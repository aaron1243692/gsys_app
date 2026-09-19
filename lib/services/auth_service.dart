import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/session.dart';
import 'api_client.dart';

class AuthService {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'gsys_mobile_token';

  Future<UserSession> login(String role, String username, String password) async {
    final data = Map<String, dynamic>.from(await ApiClient().post('$role/login', body: {'username': username, 'password': password}));
    final session = UserSession(token: data['token'].toString(), role: data['role'].toString(), user: Map<String, dynamic>.from(data['user']));
    await _storage.write(key: _tokenKey, value: session.token);
    return session;
  }

  Future<UserSession?> restore() async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null) return null;
    try {
      final data = Map<String, dynamic>.from(await ApiClient(token: token).get('me'));
      return UserSession(token: token, role: data['role'].toString(), user: Map<String, dynamic>.from(data['user']));
    } catch (_) { await clear(); return null; }
  }

  Future<void> logout(UserSession session) async {
    try { await ApiClient(token: session.token).post('logout'); } finally { await clear(); }
  }
  Future<void> clear() => _storage.delete(key: _tokenKey);
}
