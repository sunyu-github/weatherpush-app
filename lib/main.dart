import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api/api_client.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WeatherPushApp());
}

class WeatherPushApp extends StatelessWidget {
  const WeatherPushApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '天气助手',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3B82F6),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
      ),
      themeMode: ThemeMode.system,
      home: const AuthGate(),
    );
  }
}

/// 根据 Token 是否存在决定跳转到登录页还是主页
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _api = ApiClient();
  bool _loading = true;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
    _setupPushChannel();
  }

  Future<void> _checkAuth() async {
    await _api.loadToken();
    setState(() {
      _loggedIn = _api.hasToken;
      _loading = false;
    });
  }

  /// 监听原生推送 token（APNs / 厂商SDK）
  void _setupPushChannel() {
    const channel = MethodChannel('weatherpush/push');
    channel.setMethodCallHandler((call) async {
      if (call.method == 'apnsToken') {
        final token = call.arguments as String;
        print('APNs token received: $token');
        if (_api.hasToken) {
          try {
            await _api.registerDevice(_api.userId, token, 'ios');
            print('Device token registered with backend');
          } catch (e) {
            print('Device registration failed: $e');
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_loggedIn) {
      return const HomeScreen();
    }
    return LoginScreen(onLogin: () {
      setState(() => _loggedIn = true);
    });
  }
}
