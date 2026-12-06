import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'auth/login_screen.dart';

class LanguageScreen extends StatefulWidget {
  /// true when opened from Profile > Language Settings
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

  Widget _card(String code, String title, String sub) {
    final sel = _sel == code;
    return GestureDetector(
      onTap: () => setState(() {
        _sel = code;
        L.lang = code;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: sel ? LinearGradient(colors: [AppColors.purple.withOpacity(0.35), AppColors.blue.withOpacity(0.25)]) : null,
          color: sel ? null : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: sel ? AppColors.purple : Colors.white12, width: sel ? 2 : 1),
          boxShadow: sel ? [BoxShadow(color: AppColors.purple.withOpacity(0.35), blurRadius: 24)] : [],
        ),
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(gradient: sel ? AppColors.grad : null, color: sel ? null : Colors.white10, shape: BoxShape.circle),
            child: Text(code == 'en' ? 'A' : 'अ', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Text(sub, style: const TextStyle(color: AppColors.textDim)),
            ]),
          ),
          AnimatedScale(scale: sel ? 1 : 0, duration: const Duration(milliseconds: 250), child: const Icon(Icons.check_circle_rounded, color: AppColors.green, size: 28)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return Scaffold(
      appBar: widget.fromSettings ? AppBar(title: Text(L.t('language_settings'))) : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Spacer(),
            if (!widget.fromSettings) const Center(child: BrandLogo(size: 84)),
            const SizedBox(height: 28),
            Text(L.t('choose_language'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(L.t('choose_language_sub'), style: const TextStyle(color: AppColors.textDim)),
            const SizedBox(height: 28),
            _card('en', 'English', 'Use the app in English'),
            _card('hi', 'हिंदी', 'ऐप हिंदी में इस्तेमाल करें'),
            const Spacer(),
            GradientButton(label: L.t('continue'), onPressed: _continue, icon: Icons.arrow_forward_rounded),
          ]),
        ),
      ),
    );
  }
}
