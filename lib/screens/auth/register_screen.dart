import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../main_shell.dart';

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

  Future<void> _submit() async {
    setState(() => _server = {});
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final body = {for (final e in _c.entries) e.key: (e.key == 'password' || e.key == 'confirm_password') ? e.value.text : e.value.text.trim()};
    try {
      await withLoader(context, () => auth.register(body));
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.errors.isNotEmpty) {
        setState(() => _server = e.errors);
        _form.currentState!.validate();
      }
      toast(context, e.errors.isEmpty ? e.text : L.t('fix_errors'), error: true);
      return;
    }
    if (!mounted) return;
    await showDialog(context: context, barrierDismissible: false, builder: (_) => const _SuccessDialog());
    if (!mounted) return;
    await withLoader(context, () => Future.delayed(const Duration(milliseconds: 1500)));
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(fadeRoute(const MainShell()), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    final eye = IconButton(
      icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20, color: AppColors.textDim),
      onPressed: () => setState(() => _show = !_show),
    );
    return Scaffold(
      appBar: AppBar(title: Text(L.t('create_account'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(L.t('register_sub'), style: const TextStyle(color: AppColors.textDim)),
              const SizedBox(height: 18),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: AppField(
                    controller: _c['first_name']!, label: L.t('first_name'), icon: Icons.badge_outlined, capitalization: TextCapitalization.words,
                    validator: (v) => _req('first_name', v, (s) => RegExp(r"^[A-Za-z .'-]{1,50}$").hasMatch(s) || s.runes.any((r) => r > 127), 'invalid_name'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppField(
                    controller: _c['last_name']!, label: L.t('last_name'), capitalization: TextCapitalization.words,
                    validator: (v) => _req('last_name', v, (s) => RegExp(r"^[A-Za-z .'-]{1,50}$").hasMatch(s) || s.runes.any((r) => r > 127), 'invalid_name'),
                  ),
                ),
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
                controller: _c['email']!, label: L.t('gmail'), icon: Icons.mail_outline_rounded, keyboard: TextInputType.emailAddress,
                validator: (v) => _req('email', v, (s) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s), 'invalid_email'),
              ),
              AppField(
                controller: _c['promo_code']!, label: L.t('promo_optional'), icon: Icons.local_offer_outlined, capitalization: TextCapitalization.characters,
                validator: (v) => _server['promo_code'],
              ),
              AppField(
                controller: _c['password']!, label: L.t('password'), icon: Icons.lock_outline_rounded, obscure: !_show, suffix: eye,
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
              const SizedBox(height: 8),
              GradientButton(label: L.t('create_account'), onPressed: _submit, icon: Icons.rocket_launch_rounded),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SuccessDialog extends StatefulWidget {
  const _SuccessDialog();
  @override
  State<_SuccessDialog> createState() => _SuccessDialogState();
}

class _SuccessDialogState extends State<_SuccessDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ScaleTransition(
              scale: CurvedAnimation(parent: _c, curve: Curves.elasticOut),
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [Color(0xFF22C55E), Color(0xFF10B981)]),
                  boxShadow: [BoxShadow(color: AppColors.green.withOpacity(0.5), blurRadius: 30)],
                ),
                child: const Icon(Icons.check_rounded, size: 54, color: Colors.white),
              ),
            ),
            const SizedBox(height: 18),
            Text(L.t('register_success'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(L.t('register_success_sub'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
          ]),
        ),
      ),
    );
  }
}
