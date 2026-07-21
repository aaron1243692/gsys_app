import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const _configuredApiBaseUrl = String.fromEnvironment('GSYS_API_BASE_URL');

String get apiBaseUrl {
  if (_configuredApiBaseUrl.trim().isNotEmpty) {
    return _normalizeApiBaseUrl(_configuredApiBaseUrl);
  }

  return 'http://192.168.254.108:8000/api';
}

String _normalizeApiBaseUrl(String value) {
  return value.trim().replaceFirst(RegExp(r'/+$'), '');
}

void main() {
  runApp(const MyApp());
}

class UserSession {
  const UserSession({
    required this.id,
    required this.username,
    required this.role,
  });

  final int id;
  final String username;
  final String role;

  bool get isGuardian => role == 'guardian';

  String get roleLabel => isGuardian ? 'Guardian' : 'Student';
}

class SessionStore {
  static const _idKey = 'current_user_id';
  static const _usernameKey = 'current_username';
  static const _roleKey = 'current_user_role';

  static Future<UserSession?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_idKey);
    final username = prefs.getString(_usernameKey);
    final role = prefs.getString(_roleKey);

    if (id == null || username == null || role == null) {
      return null;
    }

    return UserSession(id: id, username: username, role: role);
  }

  static Future<void> save(UserSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_idKey, session.id);
    await prefs.setString(_usernameKey, session.username);
    await prefs.setString(_roleKey, session.role);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_idKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_roleKey);
  }
}

class AuthService {
  Future<UserSession> login({
    required String role,
    required String username,
    required String password,
  }) async {
    final endpoint = role == 'guardian' ? 'guardian' : 'student';
    final uri = Uri.parse('$apiBaseUrl/$endpoint/login');
    final response = await http
        .post(
          uri,
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));

    final body = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200) {
      final message = _errorMessage(body);
      throw AuthException(message);
    }

    final user = body['user'] as Map<String, dynamic>;
    return UserSession(
      id: user['id'] as int,
      username: user['username'] as String,
      role: user['role'] as String,
    );
  }

  String _errorMessage(Map<String, dynamic> body) {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) {
        return first.first.toString();
      }
    }

    return body['message']?.toString() ?? 'Unable to login. Please try again.';
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final Future<UserSession?> _sessionFuture = SessionStore.load();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GSYS Login',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: FutureBuilder<UserSession?>(
        future: _sessionFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final session = snapshot.data;
          return session == null
              ? const HomePage()
              : DashboardPage(session: session);
        },
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Material(
              color: colorScheme.surface,
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/ccnhs-logo-nobg.png',
                      width: 44,
                      height: 44,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'GSYS',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Image.asset(
                          'assets/images/ccnhs-logo-nobg.png',
                          width: 96,
                          height: 96,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Welcome to GSYS',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Choose your account type to continue',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 32),
                        FilledButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) =>
                                    const LoginPage(role: 'student'),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Student Login'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) =>
                                    const LoginPage(role: 'guardian'),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Guardian Login'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.role});

  final String role;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _authService = AuthService();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  String get _roleLabel => widget.role == 'guardian' ? 'Guardian' : 'Student';

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = 'Enter your username and password.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final session = await _authService.login(
        role: widget.role,
        username: username,
        password: password,
      );
      await SessionStore.save(session);

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (context) => DashboardPage(session: session),
        ),
        (route) => false,
      );
    } on AuthException catch (error) {
      setState(() => _error = error.message);
    } catch (_) {
      setState(
        () => _error =
            'Cannot connect to Laravel. Check the server URL and try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 56,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '$_roleLabel Login',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sign in to continue',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _usernameController,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    enabled: !_isLoading,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    enabled: !_isLoading,
                    onSubmitted: (_) => _login(),
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _isLoading ? null : _login,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    this.page = GsysPage.dashboard,
    required this.session,
  });

  final GsysPage page;
  final UserSession session;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final pageTitle = switch (page) {
      GsysPage.dashboard => 'Dashboard',
      GsysPage.grades => 'Grades',
      GsysPage.classList => 'Class List',
      GsysPage.children => 'Children',
      GsysPage.profile => 'Profile',
    };

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            GsysHeader(selectedPage: page, session: session),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      pageTitle,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${session.roleLabel} ID: ${session.id}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum GsysPage { dashboard, grades, classList, children, profile }

class GsysHeader extends StatelessWidget {
  const GsysHeader({
    super.key,
    required this.selectedPage,
    required this.session,
  });

  final GsysPage selectedPage;
  final UserSession session;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currentPageLabel = _pageLabel(selectedPage);
    final navItems = session.isGuardian
        ? [
            _HeaderNavItem('Dashboard', GsysPage.dashboard),
            _HeaderNavItem('Children', GsysPage.children),
            _HeaderNavItem('Profile', GsysPage.profile),
          ]
        : [
            _HeaderNavItem('Dashboard', GsysPage.dashboard),
            _HeaderNavItem('Grades', GsysPage.grades),
            _HeaderNavItem('Class List', GsysPage.classList),
            _HeaderNavItem('Profile', GsysPage.profile),
          ];

    return Material(
      color: colorScheme.surface,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Row(
              mainAxisSize: MainAxisSize.max,
              children: [
                Image.asset(
                  'assets/images/ccnhs-logo-nobg.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 10),
                Text(
                  'GSYS / $currentPageLabel',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const Spacer(),
            PopupMenuButton<Object>(
              tooltip: 'Open menu',
              icon: const Icon(Icons.menu),
              onSelected: (value) async {
                if (value == 'logout') {
                  await SessionStore.clear();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<void>(
                      builder: (context) => const HomePage(),
                    ),
                    (route) => false,
                  );
                  return;
                }

                final page = value as GsysPage;
                if (page == selectedPage) return;

                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (context) =>
                        DashboardPage(page: page, session: session),
                  ),
                );
              },
              itemBuilder: (context) => [
                for (final item in navItems)
                  PopupMenuItem<GsysPage>(
                    value: item.page,
                    child: Row(
                      children: [
                        Expanded(child: Text(item.label)),
                        if (item.page == selectedPage)
                          Icon(
                            Icons.check,
                            color: colorScheme.primary,
                            size: 18,
                          ),
                      ],
                    ),
                  ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'logout',
                  child: Text('Logout'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _pageLabel(GsysPage page) {
    return switch (page) {
      GsysPage.dashboard => 'Dashboard',
      GsysPage.grades => 'Grades',
      GsysPage.classList => 'Class List',
      GsysPage.children => 'Children',
      GsysPage.profile => 'Profile',
    };
  }
}

class _HeaderNavItem {
  const _HeaderNavItem(this.label, this.page);

  final String label;
  final GsysPage page;
}
