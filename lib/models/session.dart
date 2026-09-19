class UserSession {
  const UserSession({required this.token, required this.role, required this.user});
  final String token;
  final String role;
  final Map<String, dynamic> user;
  bool get isGuardian => role == 'guardian';
  String get displayName => (user['name'] ?? user['username'] ?? '').toString();
}
