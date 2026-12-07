import 'package:flutter/material.dart';

class AppColors {
  static const Color bg = Color(0xFFE9F3FD);
  static const Color bg2 = Color(0xFFF7FAFF);
  static const Color ink = Color(0xFF0F1B33);
  static const Color dim = Color(0xFF6B7A99);
  static const Color line = Color(0xFFE2ECF8);
  static const Color blue = Color(0xFF2F8CFF);
  static const Color deep = Color(0xFF1560E8);
  static const Color sky = Color(0xFF5BBBFF);
  static const Color gold = Color(0xFFFFB020);
  static const Color green = Color(0xFF16B364);
  static const Color red = Color(0xFFEF4444);
  static const Color orange = Color(0xFFF59E0B);

  static const LinearGradient grad = LinearGradient(
    colors: [Color(0xFF55AEFF), Color(0xFF1B6EF3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient darkGrad = LinearGradient(
    colors: [Color(0xFF2F8CFF), Color(0xFF0E3FB5)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient goldGrad = LinearGradient(
    colors: [Color(0xFFFFD25A), Color(0xFFFF9A1F)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient greenGrad = LinearGradient(
    colors: [Color(0xFF3DD68C), Color(0xFF0E9F6E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const List<BoxShadow> shadow = [BoxShadow(color: Color(0x1F2F8CFF), blurRadius: 26, offset: Offset(0, 10))];
  static const List<BoxShadow> shadowSm = [BoxShadow(color: Color(0x142F8CFF), blurRadius: 14, offset: Offset(0, 5))];
}

const String kFont = 'Dexo'; // used only if assets/fonts/dexo.ttf is added (see README)

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.blue, brightness: Brightness.light)
      .copyWith(primary: AppColors.blue, onSurface: AppColors.ink, surface: Colors.white);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: kFont,
    scaffoldBackgroundColor: AppColors.bg,
    splashFactory: NoSplash.splashFactory,
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white, fontFamily: kFont),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
