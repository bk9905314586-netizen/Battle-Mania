import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
  late final AnimationController _particles = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  final List<_Dot> _dots = List.generate(40, (i) => _Dot(i));
  String? _error;
  bool _maintenance = false;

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
    try {
      final cfg = await Api.get('app/config.php');
      AppConfig.apply(cfg);
      if (mounted) setState(() {});
    } catch (_) {}

    bool valid = false;
    String? err;
    if (!AppConfig.maintenance) {
      try {
        valid = await auth.restore();
      } on ApiException catch (e) {
        err = e.text;
      }
    }
    final left = 2600 - DateTime.now().difference(started).inMilliseconds;
    if (left > 0) await Future.delayed(Duration(milliseconds: left));
    if (!mounted) return;

    if (AppConfig.maintenance) {
      setState(() {
        _maintenance = true;
      });
      return;
    }
    if (err != null) {
      setState(() {
        _error = err;
      });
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
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF0B0620), Color(0xFF07070F), Color(0xFF071228)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
          ),
        ),
        if (splash != null) CachedNetworkImage(imageUrl: splash, fit: BoxFit.cover, fadeInDuration: const Duration(milliseconds: 500), errorWidget: (_, __, ___) => const SizedBox()),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black.withOpacity(0.55), Colors.black.withOpacity(0.35), Colors.black.withOpacity(0.85)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _particles,
          builder: (_, __) => CustomPaint(painter: _ParticlePainter(_dots, _particles.value)),
        ),
        SafeArea(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const RotatingLogo(size: 110),
              const SizedBox(height: 26),
              ShaderMask(
                shaderCallback: (r) => AppColors.grad.createShader(r),
                child: Text(AppConfig.appName.toUpperCase(),
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 4, color: Colors.white)),
              ),
              const SizedBox(height: 6),
              Text(context.tr('tagline'), style: const TextStyle(color: AppColors.textDim, letterSpacing: 2, fontSize: 12)),
              const SizedBox(height: 40),
              if (_error == null && !_maintenance)
                SizedBox(
                  width: 180,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: const LinearProgressIndicator(minHeight: 4, backgroundColor: Colors.white12, color: AppColors.purple),
                  ),
                ),
              if (_error == null && !_maintenance) ...[
                const SizedBox(height: 12),
                Text(context.tr('loading'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
              ],
              if (_error != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
                ),
                const SizedBox(height: 14),
                SizedBox(width: 170, child: GradientButton(label: context.tr('retry'), height: 46, onPressed: _boot, icon: Icons.refresh_rounded)),
              ],
              if (_maintenance) ...[
                const Icon(Icons.build_circle_rounded, size: 46, color: AppColors.orange),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(context.tr('maintenance'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                ),
                const SizedBox(height: 14),
                SizedBox(width: 170, child: GradientButton(label: context.tr('retry'), height: 46, onPressed: () {
                  setState(() {
                    _maintenance = false;
                  });
                  _boot();
                })),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Dot {
  final double x, y, r, speed, phase;
  _Dot(int i)
      : x = math.Random(i * 7 + 1).nextDouble(),
        y = math.Random(i * 13 + 5).nextDouble(),
        r = 1 + math.Random(i * 3 + 2).nextDouble() * 2.6,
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
      final glow = (0.35 + 0.65 * math.sin((t * 2 + d.phase) * math.pi)).abs();
      final c = (d.phase > 0.5 ? AppColors.purple : AppColors.blue).withOpacity(0.15 + 0.5 * glow);
      canvas.drawCircle(Offset(x * s.width, y * s.height), d.r, Paint()..color = c);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) => true;
}
