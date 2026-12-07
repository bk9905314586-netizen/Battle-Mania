import 'dart:convert';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api.dart';
import '../core/constants.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/common.dart';
import 'auth/login_screen.dart';
import 'language_screen.dart';
import 'main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _particles = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
  final List<_Dot> _dots = List.generate(36, (i) => _Dot(i));
  String? _error;
  bool _maintenance = false;
  bool _ready = false; // logo/name appear once the saved or fresh server settings are known

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  @override
  void dispose() {
    _particles.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    setState(() {
      _error = null;
    });
    final started = DateTime.now();
    final lang = context.read<LangProvider>();
    final auth = context.read<AuthProvider>();
    await lang.load();

    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('cfg');
    if (cached != null) {
      try {
        AppConfig.apply(Map<String, dynamic>.from(jsonDecode(cached) as Map));
        if (mounted) setState(() => _ready = true);
      } catch (_) {}
    }
    try {
      final cfg = await Api.get('app/config.php');
      AppConfig.apply(cfg);
      await prefs.setString('cfg', jsonEncode(cfg));
    } catch (_) {}
    if (mounted) setState(() => _ready = true);

    bool valid = false;
    String? err;
    if (!AppConfig.maintenance) {
      try {
        valid = await auth.restore();
      } on ApiException catch (e) {
        err = e.text;
      }
    }
    final left = 2800 - DateTime.now().difference(started).inMilliseconds;
    if (left > 0) await Future.delayed(Duration(milliseconds: left));
    if (!mounted) return;

    if (AppConfig.maintenance) {
      setState(() => _maintenance = true);
      return;
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    final Widget next = !lang.chosen ? const LanguageScreen() : (valid ? const MainShell() : const LoginScreen());
    Navigator.of(context).pushReplacement(fadeRoute(next));
  }

  @override
  Widget build(BuildContext context) {
    final splash = AppConfig.splashUrl;
    return Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF3E9BFF), Color(0xFF1560E8), Color(0xFF0B2F8F)], begin: Alignment.topCenter, end: Alignment.bottomCenter))),
        if (splash != null) CachedNetworkImage(imageUrl: splash, fit: BoxFit.cover, fadeInDuration: const Duration(milliseconds: 600), errorWidget: (_, __, ___) => const SizedBox()),
        Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.black.withOpacity(splash != null ? 0.35 : 0.0), Colors.black.withOpacity(0.05), Colors.black.withOpacity(splash != null ? 0.55 : 0.25)], begin: Alignment.topCenter, end: Alignment.bottomCenter))),
        AnimatedBuilder(animation: _particles, builder: (_, __) => CustomPaint(painter: _ParticlePainter(_dots, _particles.value))),
        SafeArea(
          child: Center(
            child: AnimatedOpacity(
              opacity: _ready ? 1 : 0,
              duration: const Duration(milliseconds: 500),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const RotatingLogo(size: 112),
                const SizedBox(height: 28),
                Text(AppConfig.appName.toUpperCase(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 4, color: Colors.white)),
                const SizedBox(height: 6),
                Text(context.tr('tagline'), style: const TextStyle(color: Colors.white70, letterSpacing: 2.2, fontSize: 12)),
                const SizedBox(height: 44),
                if (_error == null && !_maintenance) ...[
                  SizedBox(width: 170, child: ClipRRect(borderRadius: BorderRadius.circular(99), child: const LinearProgressIndicator(minHeight: 4, backgroundColor: Colors.white24, color: Colors.white))),
                  const SizedBox(height: 12),
                  Text(context.tr('loading'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
                if (_error != null) ...[
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 32), child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white))),
                  const SizedBox(height: 16),
                  SizedBox(width: 170, child: GradientButton(label: context.tr('retry'), height: 48, gradient: const LinearGradient(colors: [Colors.white, Colors.white]), onPressed: _boot, icon: Icons.refresh_rounded)),
                ],
                if (_maintenance) ...[
                  const Icon(Icons.build_circle_rounded, size: 50, color: Colors.white),
                  const SizedBox(height: 10),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 32), child: Text(context.tr('maintenance'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white))),
                  const SizedBox(height: 16),
                  SizedBox(width: 170, child: GradientButton(label: context.tr('retry'), height: 48, onPressed: () {
                    setState(() => _maintenance = false);
                    _boot();
                  })),
                ],
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Shown for ~2 seconds after registration, then opens the app.
class WelcomeLoader extends StatefulWidget {
  const WelcomeLoader({super.key});
  @override
  State<WelcomeLoader> createState() => _WelcomeLoaderState();
}

class _WelcomeLoaderState extends State<WelcomeLoader> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) Navigator.of(context).pushAndRemoveUntil(fadeRoute(const MainShell()), (r) => false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.darkGrad),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const RotatingLogo(size: 100),
            const SizedBox(height: 26),
            Text(context.tr('register_success'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
            const SizedBox(height: 8),
            Text(context.tr('register_success_sub'), style: const TextStyle(color: Colors.white70)),
          ]),
        ),
      ),
    );
  }
}

class _Dot {
  final double x, y, r, speed, phase;
  _Dot(int i)
      : x = math.Random(i * 7 + 1).nextDouble(),
        y = math.Random(i * 13 + 5).nextDouble(),
        r = 1.2 + math.Random(i * 3 + 2).nextDouble() * 3,
        speed = 0.2 + math.Random(i * 11 + 9).nextDouble() * 0.8,
        phase = math.Random(i * 17 + 3).nextDouble();
}

class _ParticlePainter extends CustomPainter {
  final List<_Dot> dots;
  final double t;
  _ParticlePainter(this.dots, this.t);

  @override
  void paint(Canvas canvas, Size s) {
    for (final d in dots) {
      final y = (d.y - t * d.speed) % 1.0;
      final x = d.x + math.sin((t + d.phase) * math.pi * 2) * 0.02;
      final glow = math.sin((t * 2 + d.phase) * math.pi).abs();
      canvas.drawCircle(Offset(x * s.width, y * s.height), d.r, Paint()..color = Colors.white.withOpacity(0.12 + 0.4 * glow));
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) => true;
}
