import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../widgets/common.dart';

class InfoPageScreen extends StatelessWidget {
  final String type; // terms | privacy | about
  const InfoPageScreen({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final titleKey = {'terms': 'terms', 'privacy': 'privacy_policy', 'about': 'about_us'}[type] ?? 'about_us';
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(titleKey))),
      body: AsyncBody<Map<String, dynamic>>(
        load: () => Api.get('app/pages.php', q: {'type': type}),
        builder: (c, d) {
          final text = (d['content'] ?? '').toString().trim();
          if (text.isEmpty) return EmptyState(text: c.tr('page_empty'), icon: Icons.article_outlined);
          return SingleChildScrollView(padding: const EdgeInsets.all(20), child: SelectableText(text, style: const TextStyle(height: 1.6, color: Colors.white70)));
        },
      ),
    );
  }
}
