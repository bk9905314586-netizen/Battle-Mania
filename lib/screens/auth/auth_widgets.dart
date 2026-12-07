import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Blue animated header with floating shapes, used by login and register.
class AuthHero extends StatefulWidget {
  final double height;
  final bool showTagline;
  final VoidCallback? onBack;
  const AuthHero({super.key, this.height = 300, this.showTagline = true, this.onBack});
  @override
  State<AuthHero> createState() => _AuthHeroState();
}

class _AuthHeroState extends State<AuthHero> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _orb(double size, double o) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Colors.white.withOpacity(o), Colors.white.withOpacity(0)])));

  Widget _icon(IconData i, double size, double o) => Icon(i, size: size, color: Colors.white.withOpacity(o));

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value * 2 * math.pi;
        return Container(
          height: widget.height + top,
          width: double.infinity,
          decoration: const BoxDecoration(gradient: AppColors.darkGrad, borderRadius: BorderRadius.vertical(bottom: Radius.circular(48))),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(48)),
            child: Stack(children: [
              Positioned(top: -60 + 14 * math.sin(t), right: -50 + 12 * math.cos(t), child: _orb(240, 0.28)),
              Positioned(bottom: -40 + 10 * math.cos(t), left: -70 + 14 * math.sin(t), child: _orb(220, 0.2)),
              Positioned(top: 70 + top + 8 * math.sin(t + 1), left: 26 + 6 * math.cos(t), child: _icon(Icons.sports_esports_rounded, 34, 0.22)),
              Positioned(top: 120 + top + 8 * math.cos(t + 2), right: 34 + 6 * math.sin(t), child: _icon(Icons.emoji_events_rounded, 38, 0.2)),
              Positioned(bottom: 50 + 8 * math.sin(t + 3), right: 86, child: _icon(Icons.bolt_rounded, 28, 0.2)),
              Positioned(bottom: 70 + 8 * math.cos(t + 4), left: 52, child: _icon(Icons.stars_rounded, 24, 0.2)),
              if (widget.onBack != null)
                Positioned(
                  left: 16,
                  top: top + 10,
                  child: Pressable(onTap: widget.onBack, child: Container(width: 44, height: 44, decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), shape: BoxShape.circle), child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white))),
                ),
              Center(
                child: Padding(
                  padding: EdgeInsets.only(top: top, bottom: 40),
                  child: FadeSlide(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.25)), child: const BrandLogo(size: 84)),
                      const SizedBox(height: 16),
                      Text(AppConfig.appName.toUpperCase(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 3, color: Colors.white)),
                      if (widget.showTagline) ...[
                        const SizedBox(height: 8),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(99)), child: Text(L.t('tagline'), style: const TextStyle(color: Colors.white, letterSpacing: 2, fontSize: 11, fontWeight: FontWeight.w700))),
                      ],
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class AuthCard extends StatelessWidget {
  final Widget child;
  const AuthCard({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      padding: const EdgeInsets.all(1.6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: LinearGradient(colors: [Colors.white, AppColors.sky.withOpacity(0.7), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: const [BoxShadow(color: Color(0x332F8CFF), blurRadius: 36, offset: Offset(0, 16))],
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32.5)),
        child: child,
      ),
    );
  }
}

class PerkRow extends StatelessWidget {
  const PerkRow({super.key});
  @override
  Widget build(BuildContext context) {
    Widget perk(IconData i, String k) => Expanded(
          child: Column(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: AppColors.shadowSm), child: Icon(i, color: AppColors.blue, size: 24)),
            const SizedBox(height: 7),
            Text(L.t(k), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.dim)),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 6, 30, 22),
      child: Row(children: [perk(Icons.bolt_rounded, 'perk_fast'), perk(Icons.emoji_events_rounded, 'perk_win'), perk(Icons.verified_user_rounded, 'perk_secure')]),
    );
  }
}
