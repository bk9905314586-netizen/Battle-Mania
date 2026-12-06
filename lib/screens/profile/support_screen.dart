import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _form = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  int _reload = 0;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    try {
      await withLoader(context, () => Api.post('support/create.php', {'subject': _subject.text.trim(), 'message': _message.text.trim()}));
      if (!mounted) return;
      _subject.clear();
      _message.clear();
      setState(() => _reload++);
      toast(context, L.t('ticket_sent'));
    } on ApiException catch (e) {
      if (mounted) toast(context, e.errors.isEmpty ? e.text : e.errors.values.first, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('help_support'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
        if (AppConfig.supportEmail.isNotEmpty || AppConfig.supportPhone.isNotEmpty)
          GlassCard(
            child: Column(children: [
              if (AppConfig.supportEmail.isNotEmpty) InfoRow(context.tr('email'), AppConfig.supportEmail, trailing: InkWell(onTap: () => copyText(context, AppConfig.supportEmail), child: const Icon(Icons.copy_rounded, size: 15, color: AppColors.textDim))),
              if (AppConfig.supportPhone.isNotEmpty) InfoRow(context.tr('phone'), AppConfig.supportPhone, trailing: InkWell(onTap: () => copyText(context, AppConfig.supportPhone), child: const Icon(Icons.copy_rounded, size: 15, color: AppColors.textDim))),
            ]),
          ),
        SectionTitle(context.tr('new_request')),
        Form(
          key: _form,
          child: Column(children: [
            AppField(controller: _subject, label: context.tr('subject'), icon: Icons.title_rounded, validator: (v) => (v == null || v.trim().length < 3) ? L.t('required') : null),
            AppField(controller: _message, label: context.tr('message'), maxLines: 4, validator: (v) => (v == null || v.trim().length < 10) ? L.t('min_10_chars') : null),
            GradientButton(label: context.tr('submit'), icon: Icons.send_rounded, onPressed: _send),
          ]),
        ),
        SectionTitle(context.tr('my_requests')),
        AsyncBody<List<Map<String, dynamic>>>(
          key: ValueKey(_reload),
          compact: true,
          load: () async => asList((await Api.get('support/list.php', q: {'limit': 30}))['items']),
          builder: (c, items) {
            if (items.isEmpty) return EmptyState(text: c.tr('no_requests'), icon: Icons.support_agent_outlined);
            return Column(children: [
              for (final t in items)
                GlassCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Expanded(child: Text((t['subject'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w800))), StatusChip((t['status'] ?? '').toString())]),
                    Text('${t['ticket_ref']}  •  ${fmtDateTime(t['created_at'])}', style: const TextStyle(fontSize: 11, color: AppColors.textDim)),
                    const SizedBox(height: 6),
                    Text((t['message'] ?? '').toString(), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    if ((t['admin_reply'] ?? '').toString().isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(10),
                        width: double.infinity,
                        decoration: BoxDecoration(color: AppColors.green.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                        child: Text('${c.tr('reply')}: ${t['admin_reply']}', style: const TextStyle(fontSize: 13)),
                      ),
                  ]),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}
