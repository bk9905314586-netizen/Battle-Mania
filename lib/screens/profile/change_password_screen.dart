import 'package:flutter/material.dart';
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
    try {
      await withLoader(context, () => Api.post('profile/change_password.php', {'current_password': _cur.text, 'new_password': _new.text, 'confirm_password': _con.text}));
      if (!mounted) return;
      toast(context, L.t('password_changed'));
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.errors.isNotEmpty) {
        setState(() => _server = e.errors);
        _form.currentState!.validate();
      }
      toast(context, e.errors.isEmpty ? e.text : L.t('fix_errors'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eye = IconButton(icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20, color: AppColors.textDim), onPressed: () => setState(() => _show = !_show));
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('change_password'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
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
            AppField(
              controller: _con, label: context.tr('confirm_password'), icon: Icons.lock_reset_rounded, obscure: !_show,
              validator: (v) => (v != _new.text) ? L.t('password_mismatch') : _server['confirm_password'],
            ),
            const SizedBox(height: 10),
            GradientButton(label: context.tr('save'), icon: Icons.check_rounded, onPressed: _save),
          ]),
        ),
      ),
    );
  }
}
