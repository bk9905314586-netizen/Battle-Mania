import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _first;
  late final TextEditingController _last;
  late final TextEditingController _uid;
  late final TextEditingController _ffName;
  Map<String, String> _server = {};

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user ?? {};
    _first = TextEditingController(text: (u['first_name'] ?? '').toString());
    _last = TextEditingController(text: (u['last_name'] ?? '').toString());
    _uid = TextEditingController(text: (u['free_fire_uid'] ?? '').toString());
    _ffName = TextEditingController(text: (u['free_fire_name'] ?? '').toString());
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _uid.dispose();
    _ffName.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _server = {});
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    try {
      await withLoader(context, () async {
        await Api.post('profile/update.php', {
          'first_name': _first.text.trim(),
          'last_name': _last.text.trim(),
          'free_fire_uid': _uid.text.trim(),
          'free_fire_name': _ffName.text.trim(),
          'language': L.lang,
        });
        await auth.refreshUser();
      });
      if (!mounted) return;
      toast(context, L.t('profile_updated'));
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
    final u = context.read<AuthProvider>().user ?? {};
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('edit_profile'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppField(controller: _first, label: context.tr('first_name'), icon: Icons.badge_outlined, capitalization: TextCapitalization.words, validator: (v) => (v == null || v.trim().isEmpty) ? L.t('required') : _server['first_name']),
            AppField(controller: _last, label: context.tr('last_name'), icon: Icons.badge_outlined, capitalization: TextCapitalization.words, validator: (v) => (v == null || v.trim().isEmpty) ? L.t('required') : _server['last_name']),
            AppField(controller: _uid, label: context.tr('ff_uid'), icon: Icons.sports_esports_rounded, keyboard: TextInputType.number, maxLength: 20, formatters: [FilteringTextInputFormatter.digitsOnly], validator: (v) => _server['free_fire_uid']),
            AppField(controller: _ffName, label: context.tr('ff_name'), icon: Icons.person_pin_rounded),
            Text(context.tr('cant_change_note'), style: const TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 6),
            Text('${context.tr('username')}: ${u['username']}  •  ${context.tr('mobile')}: ${u['mobile']}  •  ${context.tr('gmail')}: ${u['email']}', style: const TextStyle(fontSize: 12, color: Colors.white54)),
            const SizedBox(height: 22),
            GradientButton(label: context.tr('save'), icon: Icons.check_rounded, onPressed: _save),
          ]),
        ),
      ),
    );
  }
}
