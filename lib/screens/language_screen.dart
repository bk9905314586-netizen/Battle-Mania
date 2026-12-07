import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'auth/login_screen.dart';

class LanguageScreen extends StatefulWidget {
  final bool fromSettings;
  const LanguageScreen({super.key, this.fromSettings = false});
  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late String _sel = L.lang;

  Future<void> _continue() async {
    final lang = context.read<LangProvider>();
    await lang.set(_sel);
    if (!mounted) return;
    if (widget.fromSettings) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(fadeRoute(const LoginScreen()));
    }
  }

  Widget _card(String code, String title, String sub, int i) {
    final sel = _sel == code;
    return FadeSlide(
      index: i,
      child: Pressable(
        onTap: () => setState(() {
          _sel = code;
          L.lang = code;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: sel ? AppColors.grad : null,
            color: sel ? null : Colors.white,
            borderRadius: BorderRadius.circular(26),
            boxShadow: sel ? [BoxShadow(color: AppColors.blue.withOpacity(0.4), blurRadius: 26, offset: const Offset(0, 12))] : AppColors.shadowSm,
          ),
          child: Row(children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: sel ? Colors.white.withOpacity(0.25) : const Color(0xFFEAF3FF), shape: BoxShape.circle),
              child: Text(code == 'en' ? 'A' : 'अ', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: sel ? Colors.white : AppColors.blue)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: sel ? Colors.white : AppColors.ink)),
                Text(sub, style: TextStyle(color: sel ? Colors.white70 : AppColors.dim, fontSize: 13)),
              ]),
            ),
            AnimatedScale(scale: sel ? 1 : 0, duration: const Duration(milliseconds: 260), curve: Curves.easeOutBack, child: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 30)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Spacer(),
        if (!widget.fromSettings) const Center(child: FadeSlide(child: BrandLogo(size: 92))),
        const SizedBox(height: 30),
        FadeSlide(index: 1, child: Text(L.t('choose_language'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900))),
        const SizedBox(height: 6),
        FadeSlide(index: 2, child: Text(L.t('choose_language_sub'), style: const TextStyle(color: AppColors.dim))),
        const SizedBox(height: 28),
        _card('en', 'English', 'Use the app in English', 3),
        _card('hi', 'हिंदी', 'ऐप हिंदी में इस्तेमाल करें', 4),
        const Spacer(),
        GradientButton(label: L.t('continue'), onPressed: _continue, icon: Icons.arrow_forward_rounded),
      ]),
    );
    if (widget.fromSettings) return AppScaffold(title: L.t('language_settings'), body: content);
    return Scaffold(body: GradientBg(child: SafeArea(child: content)));
  }
}
