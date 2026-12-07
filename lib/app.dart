import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/nav.dart';
import 'core/theme.dart';
import 'screens/splash_screen.dart';

class BattleManiaApp extends StatelessWidget {
  const BattleManiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    return MaterialApp(
      navigatorKey: navKey,
      title: 'Battle Mania',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final s = mq.textScaler.scale(1.0);
        final fixed = s > 1.0 ? 1.0 : (s < 0.9 ? 0.9 : s); // keep sizes the way they were designed
        return MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(fixed)), child: child!);
      },
      home: const SplashScreen(),
    );
  }
}
