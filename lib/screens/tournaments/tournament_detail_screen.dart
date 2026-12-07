import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../contests/contest_widgets.dart';

class TournamentDetailScreen extends StatefulWidget {
  final int id;
  const TournamentDetailScreen({super.key, required this.id});
  @override
  State<TournamentDetailScreen> createState() => _TournamentDetailScreenState();
}

class _TournamentDetailScreenState extends State<TournamentDetailScreen> {
  final GlobalKey<AsyncBodyState<Map<String, dynamic>>> _k = GlobalKey();

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return AppScaffold(
      title: context.tr('tournament'),
      body: AsyncBody<Map<String, dynamic>>(
        key: _k,
        load: () => Api.get('tournaments/details.php', q: {'id': widget.id}),
        builder: (c, d) {
          final t = asMap(d['tournament']);
          final matches = asList(d['matches']);
          final rules = (t['rules'] ?? '').toString();
          final desc = (t['description'] ?? '').toString();
          return ListView(padding: const EdgeInsets.only(bottom: 40), children: [
            FadeSlide(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Stack(children: [
                  Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: AppColors.shadow), child: Img(t['image_url']?.toString(), width: double.infinity, height: 190, radius: 28, placeholder: Icons.emoji_events_rounded)),
                  Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: LinearGradient(colors: [Colors.transparent, Colors.black.withOpacity(0.75)], begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
                  Positioned(left: 16, right: 16, bottom: 14, child: Text((t['name'] ?? '').toString(), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Colors.white))),
                  Positioned(top: 12, right: 12, child: StatusChip((t['status'] ?? '').toString())),
                ]),
              ),
            ),
            AppCard(
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(children: [
                InfoRow(c.tr('game_mode'), (t['game_mode'] ?? '').toString().replaceAll('_', ' ').toUpperCase()),
                InfoRow(c.tr('prize_pool'), '', trailing: CoinText(t['total_prize_pool'])),
                InfoRow(c.tr('entry_fee'), '', trailing: CoinText(t['entry_fee'])),
                InfoRow(c.tr('per_kill'), '', trailing: CoinText(t['per_kill_reward'])),
                InfoRow(c.tr('start'), fmtDateTime(t['start_at'])),
              ]),
            ),
            if (desc.isNotEmpty) ...[SectionTitle(c.tr('description')), Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text(desc, style: const TextStyle(color: AppColors.dim, height: 1.55)))],
            if (rules.isNotEmpty) ...[SectionTitle(c.tr('rules')), AppCard(margin: const EdgeInsets.symmetric(horizontal: 16), child: SizedBox(width: double.infinity, child: Text(rules, style: const TextStyle(color: AppColors.dim, height: 1.55))))],
            SectionTitle(c.tr('matches')),
            if (matches.isEmpty) EmptyState(text: c.tr('no_matches'), icon: Icons.sports_esports_outlined),
            for (int i = 0; i < matches.length; i++)
              FadeSlide(
                index: i,
                child: MatchCard(
                  m: {...matches[i], 'tournament_name': t['name'], 'image_url': matches[i]['image_url'] ?? t['image_url'], 'available_slots': matches[i]['available_slots']},
                  onChanged: () => _k.currentState?.reload(),
                ),
              ),
          ]);
        },
      ),
    );
  }
}
