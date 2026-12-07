import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../splash_screen.dart';
import 'auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _c = {for (final k in ['first_name', 'last_name', 'username', 'mobile', 'email', 'promo_code', 'password', 'confirm_password']) k: TextEditingController()};
  Map<String, String> _server = {};
  bool _show = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _req(String k, String? v, bool Function(String) ok, String msgKey) {
    if (v == null || v.trim().isEmpty) return L.t('required');
    if (!ok(v.trim())) return L.t(msgKey);
    return _server[k];
  }

  bool _name(String s) => RegExp(r"^[A-Za-z .'-]{1,50}$").hasMatch(s) || s.runes.any((r) => r > 127);

  Future<void> _submit() async {
    setState(() => _server = {});
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final body = <String, dynamic>{for (final e in _c.entries) e.key: (e.key == 'password' || e.key == 'confirm_password') ? e.value.text : e.value.text.trim()};
    setState(() => _busy = true);
    try {
      await auth.register(body);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (e.errors.isNotEmpty) _server = e.errors;
      });
      if (e.errors.isNotEmpty) _form.currentState!.validate();
      showPopup(context, title: L.t('register_failed'), message: e.errors.isEmpty ? e.text : L.t('fix_errors'), icon: Icons.error_rounded, color: AppColors.red);
      return;
    }
    if (!mounted) return;
    await showPopup(context, title: L.t('register_success'), message: L.t('register_success_sub'), icon: Icons.check_rounded, color: AppColors.green, primary: L.t('continue'));
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(fadeRoute(const WelcomeLoader()), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    final eye = IconButton(icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20, color: AppColors.dim), onPressed: () => setState(() => _show = !_show));
    return Scaffold(
      body: GradientBg(
        child: SingleChildScrollView(
          child: Column(children: [
            AuthHero(height: 230, showTagline: false, onBack: () => Navigator.of(context).maybePop()),
            Transform.translate(
              offset: const Offset(0, -34),
              child: FadeSlide(
                index: 2,
                child: AuthCard(
                  child: Form(
                    key: _form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(L.t('create_account'), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(L.t('register_sub'), style: const TextStyle(color: AppColors.dim, fontSize: 13)),
                      const SizedBox(height: 20),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: AppField(controller: _c['first_name']!, label: L.t('first_name'), icon: Icons.badge_rounded, capitalization: TextCapitalization.words, validator: (v) => _req('first_name', v, _name, 'invalid_name'))),
                        const SizedBox(width: 10),
                        Expanded(child: AppField(controller: _c['last_name']!, label: L.t('last_name'), capitalization: TextCapitalization.words, validator: (v) => _req('last_name', v, _name, 'invalid_name'))),
                      ]),
                      AppField(
                        controller: _c['username']!, label: L.t('username'), icon: Icons.alternate_email_rounded, maxLength: 20,
                        formatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_]'))],
                        validator: (v) => _req('username', v, (s) => RegExp(r'^[A-Za-z0-9_]{3,20}$').hasMatch(s), 'invalid_username'),
                      ),
                      AppField(
                        controller: _c['mobile']!, label: L.t('mobile'), icon: Icons.phone_android_rounded, keyboard: TextInputType.phone, maxLength: 10,
                        formatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (v) => _req('mobile', v, (s) => RegExp(r'^[6-9][0-9]{9}$').hasMatch(s), 'invalid_mobile'),
                      ),
                      AppField(
                        controller: _c['email']!, label: L.t('gmail'), icon: Icons.mail_rounded, keyboard: TextInputType.emailAddress,
                        validator: (v) => _req('email', v, (s) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s), 'invalid_email'),
                      ),
                      AppField(controller: _c['promo_code']!, label: L.t('promo_optional'), icon: Icons.card_giftcard_rounded, capitalization: TextCapitalization.characters, validator: (v) => _server['promo_code']),
                      AppField(
                        controller: _c['password']!, label: L.t('password'), icon: Icons.lock_rounded, obscure: !_show, suffix: eye,
                        validator: (v) {
                          if (v == null || v.isEmpty) return L.t('required');
                          if (v.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'[0-9]').hasMatch(v)) return L.t('invalid_password');
                          return _server['password'];
                        },
                      ),
                      AppField(
                        controller: _c['confirm_password']!, label: L.t('confirm_password'), icon: Icons.lock_reset_rounded, obscure: !_show,
                        validator: (v) {
                          if (v == null || v.isEmpty) return L.t('required');
                          if (v != _c['password']!.text) return L.t('password_mismatch');
                          return _server['confirm_password'];
                        },
                      ),
                      const SizedBox(height: 4),
                      GradientButton(label: L.t('create_account'), onPressed: _submit, loading: _busy, icon: Icons.rocket_launch_rounded),
                      const SizedBox(height: 6),
                    ]),
                  ),
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -20),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(L.t('have_account'), style: const TextStyle(color: AppColors.dim)),
                TextButton(onPressed: () => Navigator.of(context).maybePop(), child: Text(L.t('login'), style: const TextStyle(fontWeight: FontWeight.w900))),
              ]),
            ),
            const SizedBox(height: 10),
          ]),
        ),
      ),
    );
  }
}
