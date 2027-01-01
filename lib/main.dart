import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'data/store.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  store.syncFromBackend();
  runApp(const JmvApp());
}

class JmvApp extends StatelessWidget {
  const JmvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
