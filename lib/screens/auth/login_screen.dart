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
    try {
      await withLoader(context, () => auth.login(_id.text.trim(), _pw.text, _remember));
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(fadeRoute(const MainShell()), (r) => false);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.text, error: true);
    }
  }

  void _forgot() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(L.t('forgot_password')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(L.t('forgot_msg'), style: const TextStyle(color: AppColors.textDim)),
          const SizedBox(height: 12),
          if (AppConfig.supportEmail.isNotEmpty) SelectableText('✉  ${AppConfig.supportEmail}'),
          if (AppConfig.supportPhone.isNotEmpty) SelectableText('☎  ${AppConfig.supportPhone}'),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(L.t('ok')))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return Scaffold(
      body: Stack(children: [
        Positioned(top: -120, right: -80, child: _glow(AppColors.purple, 300)),
        Positioned(bottom: -140, left: -90, child: _glow(AppColors.blue, 300)),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Form(
                key: _form,
                child: Column(children: [
                  const BrandLogo(size: 84),
                  const SizedBox(height: 16),
                  ShaderMask(
                    shaderCallback: (r) => AppColors.grad.createShader(r),
                    child: Text(AppConfig.appName.toUpperCase(), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 3, color: Colors.white)),
                  ),
                  const SizedBox(height: 26),
                  GlassCard(
                    blur: true,
                    padding: const EdgeInsets.all(20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(L.t('welcome_back'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(L.t('login_sub'), style: const TextStyle(color: AppColors.textDim)),
                      const SizedBox(height: 20),
                      AppField(
                        controller: _id,
                        label: L.t('mobile_or_email'),
                        icon: Icons.person_outline_rounded,
                        keyboard: TextInputType.emailAddress,
                        validator: (v) => (v == null || v.trim().isEmpty) ? L.t('required') : null,
                      ),
                      AppField(
                        controller: _pw,
                        label: L.t('password'),
                        icon: Icons.lock_outline_rounded,
                        obscure: !_show,
                        validator: (v) => (v == null || v.isEmpty) ? L.t('required') : null,
                        suffix: IconButton(
                          icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20, color: AppColors.textDim),
                          onPressed: () => setState(() => _show = !_show),
                        ),
                      ),
                      Row(children: [
                        SizedBox(
                          width: 26,
                          child: Checkbox(value: _remember, activeColor: AppColors.purple, onChanged: (v) => setState(() => _remember = v ?? true)),
                        ),
                        const SizedBox(width: 6),
                        Expanded(child: Text(L.t('remember_me'), style: const TextStyle(fontSize: 13))),
                        TextButton(onPressed: _forgot, child: Text(L.t('forgot_password'), style: const TextStyle(fontSize: 13))),
                      ]),
                      const SizedBox(height: 10),
                      GradientButton(label: L.t('login'), onPressed: _submit, icon: Icons.login_rounded),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(L.t('no_account'), style: const TextStyle(color: AppColors.textDim)),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(slideRoute(const RegisterScreen())),
                      child: Text(L.t('create_account'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _glow(Color c, double s) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c.withOpacity(0.35), Colors.transparent])),
      );
}
