import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
  bool _busy = false;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await Api.post('support/create.php', {'subject': _subject.text.trim(), 'message': _message.text.trim()});
      if (!mounted) return;
      _subject.clear();
      _message.clear();
      setState(() {
        _busy = false;
        _reload++;
      });
      showPopup(context, title: L.t('ticket_sent'), icon: Icons.check_rounded, color: AppColors.green);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showPopup(context, title: L.t('save_failed'), message: e.errors.isEmpty ? e.text : e.errors.values.first, icon: Icons.error_rounded, color: AppColors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return AppScaffold(
      title: context.tr('help_support'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 40), children: [
        if (AppConfig.supportEmail.isNotEmpty || AppConfig.supportPhone.isNotEmpty)
          AppCard(
            child: Column(children: [
              if (AppConfig.supportEmail.isNotEmpty) InfoRow(context.tr('email'), AppConfig.supportEmail, trailing: Pressable(onTap: () => copyText(context, AppConfig.supportEmail), child: const Icon(Icons.copy_rounded, size: 16, color: AppColors.blue))),
              if (AppConfig.supportPhone.isNotEmpty) InfoRow(context.tr('phone'), AppConfig.supportPhone, trailing: Pressable(onTap: () => copyText(context, AppConfig.supportPhone), child: const Icon(Icons.copy_rounded, size: 16, color: AppColors.blue))),
            ]),
          ),
        SectionTitle(context.tr('new_request')),
        Form(
          key: _form,
          child: AppCard(
            child: Column(children: [
              AppField(controller: _subject, label: context.tr('subject'), icon: Icons.title_rounded, validator: (v) => (v == null || v.trim().length < 3) ? L.t('required') : null),
              AppField(controller: _message, label: context.tr('message'), maxLines: 4, validator: (v) => (v == null || v.trim().length < 10) ? L.t('min_10_chars') : null),
              GradientButton(label: context.tr('submit'), icon: Icons.send_rounded, loading: _busy, onPressed: _send),
            ]),
          ),
        ),
        SectionTitle(context.tr('my_requests')),
        AsyncBody<List<Map<String, dynamic>>>(
          key: ValueKey(_reload),
          skeleton: const SkeletonList(count: 2, height: 100),
          load: () async => asList((await Api.get('support/list.php', q: {'limit': 30}))['items']),
          builder: (c, items) {
            if (items.isEmpty) return EmptyState(text: c.tr('no_requests'), icon: Icons.support_agent_outlined);
            return Column(children: [
              for (final t in items)
                AppCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Expanded(child: Text((t['subject'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w800))), StatusChip((t['status'] ?? '').toString())]),
                    Text('${t['ticket_ref']}  •  ${fmtDateTime(t['created_at'])}', style: const TextStyle(fontSize: 11, color: AppColors.dim)),
                    const SizedBox(height: 6),
                    Text((t['message'] ?? '').toString(), style: const TextStyle(color: AppColors.dim, fontSize: 13)),
                    if ((t['admin_reply'] ?? '').toString().isNotEmpty)
                      Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(12), width: double.infinity, decoration: BoxDecoration(color: AppColors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(14)), child: Text('${c.tr('reply')}: ${t['admin_reply']}', style: const TextStyle(fontSize: 13))),
                  ]),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}
