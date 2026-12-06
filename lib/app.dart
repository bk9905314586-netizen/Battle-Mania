import 'package:flutter/material.dart';
import 'core/nav.dart';
import 'core/theme.dart';
import 'screens/splash_screen.dart';

class BattleManiaApp extends StatelessWidget {
  const BattleManiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navKey,
      title: 'Battle Mania',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const SplashScreen(),
    );
  }
}
