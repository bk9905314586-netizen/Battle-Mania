import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class InfoPageScreen extends StatelessWidget {
  final String type; // terms | privacy | about
  const InfoPageScreen({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    final titleKey = {'terms': 'terms', 'privacy': 'privacy_policy', 'about': 'about_us'}[type] ?? 'about_us';
    return AppScaffold(
      title: context.tr(titleKey),
      body: AsyncBody<Map<String, dynamic>>(
        load: () => Api.get('app/pages.php', q: {'type': type}),
        builder: (c, d) {
          final text = (d['content'] ?? '').toString().trim();
          if (text.isEmpty) return EmptyState(text: c.tr('page_empty'), icon: Icons.article_outlined);
          return SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 40), child: AppCard(child: SizedBox(width: double.infinity, child: SelectableText(text, style: const TextStyle(height: 1.65, color: AppColors.dim)))));
        },
      ),
    );
  }
}
