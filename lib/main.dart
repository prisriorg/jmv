import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'data/api_service.dart';
import 'data/store.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();
bool _redirectingToLogin = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await store.loadLocalState();

  ApiService.onUnauthorized = () {
    if (_redirectingToLogin) return;
    _redirectingToLogin = true;
    store.logout();
    rootNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
    Future.delayed(const Duration(milliseconds: 500), () {
      _redirectingToLogin = false;
    });
  };

  store.syncFromBackend();
  runApp(const JmvApp());
}

class JmvApp extends StatelessWidget {
  const JmvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: 'JMV',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: wine, primary: wine),
        scaffoldBackgroundColor: cream,
      ),
      home: const SplashScreen(),
    );
  }
}
