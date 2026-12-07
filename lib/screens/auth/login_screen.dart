import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api.dart';
import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../main_shell.dart';
import 'auth_widgets.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _pw = TextEditingController();
  bool _show = false;
  bool _remember = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final v = p.getString('last_identifier');
      if (v != null && mounted) _id.text = v;
    });
  }

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    setState(() => _busy = true);
    try {
      await auth.login(_id.text.trim(), _pw.text, _remember);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(fadeRoute(const MainShell()), (r) => false);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showPopup(context, title: L.t('login_failed'), message: e.text, icon: Icons.lock_rounded, color: AppColors.red);
      }
    }
  }

  void _forgot() {
    final extra = [if (AppConfig.supportEmail.isNotEmpty) '✉  ${AppConfig.supportEmail}', if (AppConfig.supportPhone.isNotEmpty) '☎  ${AppConfig.supportPhone}'].join('\n');
    showPopup(context, title: L.t('forgot_password'), message: '${L.t('forgot_msg')}\n\n$extra', icon: Icons.help_rounded, color: AppColors.orange);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return Scaffold(
      body: GradientBg(
        child: SingleChildScrollView(
          child: Column(children: [
            const AuthHero(),
            Transform.translate(
              offset: const Offset(0, -34),
              child: FadeSlide(
                index: 2,
                child: AuthCard(
                  child: Form(
                    key: _form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(L.t('welcome_back'), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(L.t('login_sub'), style: const TextStyle(color: AppColors.dim, fontSize: 13)),
                      const SizedBox(height: 20),
                      AppField(controller: _id, label: L.t('mobile_or_email'), icon: Icons.person_rounded, keyboard: TextInputType.emailAddress, validator: (v) => (v == null || v.trim().isEmpty) ? L.t('required') : null),
                      AppField(
                        controller: _pw, label: L.t('password'), icon: Icons.lock_rounded, obscure: !_show,
                        validator: (v) => (v == null || v.isEmpty) ? L.t('required') : null,
                        suffix: IconButton(icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20, color: AppColors.dim), onPressed: () => setState(() => _show = !_show)),
                      ),
                      Row(children: [
                        Pressable(
                          onTap: () => setState(() => _remember = !_remember),
                          child: Row(children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(gradient: _remember ? AppColors.grad : null, color: _remember ? null : Colors.white, border: Border.all(color: _remember ? Colors.transparent : AppColors.line, width: 1.6), borderRadius: BorderRadius.circular(7)),
                              child: _remember ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
                            ),
                            const SizedBox(width: 8),
                            Text(L.t('remember_me'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                        const Spacer(),
                        TextButton(onPressed: _forgot, child: Text(L.t('forgot_password'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                      ]),
                      const SizedBox(height: 8),
                      GradientButton(label: L.t('login'), onPressed: _submit, loading: _busy, icon: Icons.login_rounded),
                      const SizedBox(height: 6),
                    ]),
                  ),
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -20),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(L.t('no_account'), style: const TextStyle(color: AppColors.dim)),
                TextButton(onPressed: () => Navigator.of(context).push(slideRoute(const RegisterScreen())), child: Text(L.t('create_account'), style: const TextStyle(fontWeight: FontWeight.w900))),
              ]),
            ),
            const SizedBox(height: 10),
          ]),
        ),
      ),
    );
  }
}
