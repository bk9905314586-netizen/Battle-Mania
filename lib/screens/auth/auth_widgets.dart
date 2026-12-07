import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Blue curved header with logo, used by login and register.
class AuthHero extends StatelessWidget {
  final double height;
  final bool showTagline;
  final VoidCallback? onBack;
  const AuthHero({super.key, this.height = 290, this.showTagline = true, this.onBack});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      height: height + top,
      width: double.infinity,
      decoration: const BoxDecoration(gradient: AppColors.darkGrad, borderRadius: BorderRadius.vertical(bottom: Radius.circular(46))),
      child: Stack(children: [
        Positioned(top: -50, right: -40, child: _circle(190, 0.12)),
        Positioned(bottom: 30, left: -60, child: _circle(170, 0.09)),
        Positioned(top: 90 + top, right: 40, child: _circle(46, 0.14)),
        if (onBack != null)
          Positioned(
            left: 16,
            top: top + 10,
            child: Pressable(onTap: onBack, child: Container(width: 44, height: 44, decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle), child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white))),
          ),
        Center(
          child: Padding(
            padding: EdgeInsets.only(top: top, bottom: 34),
            child: FadeSlide(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const BrandLogo(size: 86),
                const SizedBox(height: 16),
                Text(AppConfig.appName.toUpperCase(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 3, color: Colors.white)),
                if (showTagline) ...[const SizedBox(height: 4), Text(L.t('tagline'), style: const TextStyle(color: Colors.white70, letterSpacing: 2, fontSize: 11.5))],
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _circle(double s, double o) => Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(o)));
}

class AuthCard extends StatelessWidget {
  final Widget child;
  const AuthCard({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.97), borderRadius: BorderRadius.circular(32), boxShadow: AppColors.shadow),
      child: child,
    );
  }
}
