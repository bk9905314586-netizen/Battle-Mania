import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _cur = TextEditingController();
  final _new = TextEditingController();
  final _con = TextEditingController();
  Map<String, String> _server = {};
  bool _show = false;
  bool _busy = false;

  @override
  void dispose() {
    _cur.dispose();
    _new.dispose();
    _con.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _server = {});
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await Api.post('profile/change_password.php', {'current_password': _cur.text, 'new_password': _new.text, 'confirm_password': _con.text});
      if (!mounted) return;
      await showPopup(context, title: L.t('password_changed'), icon: Icons.check_rounded, color: AppColors.green);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (e.errors.isNotEmpty) _server = e.errors;
      });
      if (e.errors.isNotEmpty) _form.currentState!.validate();
      showPopup(context, title: L.t('save_failed'), message: e.errors.isEmpty ? e.text : L.t('fix_errors'), icon: Icons.error_rounded, color: AppColors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    final eye = IconButton(icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20, color: AppColors.dim), onPressed: () => setState(() => _show = !_show));
    return AppScaffold(
      title: context.tr('change_password'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        child: Form(
          key: _form,
          child: AppCard(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
            child: Column(children: [
              AppField(controller: _cur, label: context.tr('current_password'), icon: Icons.lock_outline_rounded, obscure: !_show, suffix: eye, validator: (v) => (v == null || v.isEmpty) ? L.t('required') : _server['current_password']),
              AppField(
                controller: _new, label: context.tr('new_password'), icon: Icons.lock_rounded, obscure: !_show,
                validator: (v) {
                  if (v == null || v.isEmpty) return L.t('required');
                  if (v.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'[0-9]').hasMatch(v)) return L.t('invalid_password');
                  return _server['new_password'];
                },
              ),
              AppField(controller: _con, label: context.tr('confirm_password'), icon: Icons.lock_reset_rounded, obscure: !_show, validator: (v) => (v != _new.text) ? L.t('password_mismatch') : _server['confirm_password']),
              const SizedBox(height: 8),
              GradientButton(label: context.tr('save'), icon: Icons.check_rounded, loading: _busy, onPressed: _save),
            ]),
          ),
        ),
      ),
    );
  }
}
