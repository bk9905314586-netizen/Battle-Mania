import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'match_detail_screen.dart';

class TournamentDetailScreen extends StatelessWidget {
  final int id;
  const TournamentDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('tournament'))),
      body: AsyncBody<Map<String, dynamic>>(
        load: () => Api.get('tournaments/details.php', q: {'id': id}),
        builder: (c, d) {
          final t = asMap(d['tournament']);
          final matches = asList(d['matches']);
          final rules = (t['rules'] ?? '').toString();
          final desc = (t['description'] ?? '').toString();
          return ListView(padding: const EdgeInsets.only(bottom: 30), children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Stack(children: [
                Img(t['image_url']?.toString(), width: double.infinity, height: 190, radius: 20, placeholder: Icons.emoji_events_rounded),
                Positioned.fill(child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: LinearGradient(colors: [Colors.transparent, Colors.black.withOpacity(0.8)], begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
                Positioned(left: 14, right: 14, bottom: 12, child: Text((t['name'] ?? '').toString(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900))),
                Positioned(top: 10, right: 10, child: StatusChip((t['status'] ?? '').toString())),
              ]),
            ),
            GlassCard(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(children: [
                InfoRow(c.tr('game_mode'), (t['game_mode'] ?? '').toString().replaceAll('_', ' ').toUpperCase()),
                InfoRow(c.tr('prize_pool'), '${fmtCoins(t['total_prize_pool'])} ${c.tr('coins')}'),
                InfoRow(c.tr('entry_fee'), '${fmtCoins(t['entry_fee'])} ${c.tr('coins')}'),
                InfoRow(c.tr('per_kill'), '${fmtCoins(t['per_kill_reward'])} ${c.tr('coins')}'),
                InfoRow(c.tr('start'), fmtDateTime(t['start_at'])),
              ]),
            ),
            if (desc.isNotEmpty) ...[SectionTitle(c.tr('description')), Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(desc, style: const TextStyle(color: Colors.white70, height: 1.5)))],
            if (rules.isNotEmpty) ...[SectionTitle(c.tr('rules')), GlassCard(margin: const EdgeInsets.symmetric(horizontal: 16), child: SizedBox(width: double.infinity, child: Text(rules, style: const TextStyle(color: Colors.white70, height: 1.5))))],
            SectionTitle(c.tr('matches')),
            if (matches.isEmpty) EmptyState(text: c.tr('no_matches'), icon: Icons.sports_esports_outlined),
            for (final m in matches) _MatchTile(m: m),
          ]);
        },
      ),
    );
  }
}

class _MatchTile extends StatelessWidget {
  final Map<String, dynamic> m;
  const _MatchTile({required this.m});

  @override
  Widget build(BuildContext context) {
    final joined = m['is_joined'] == true;
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      onTap: () => Navigator.of(context).push(slideRoute(MatchDetailScreen(matchId: toI(m['id'])))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text((m['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          if (joined) Container(margin: const EdgeInsets.only(right: 6), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: AppColors.green.withOpacity(0.16), borderRadius: BorderRadius.circular(99)), child: Text(context.tr('joined_badge'), style: const TextStyle(color: AppColors.green, fontSize: 11, fontWeight: FontWeight.w800))),
          StatusChip((m['status'] ?? '').toString()),
        ]),
        const SizedBox(height: 4),
        Text('${context.tr('match_id')}: ${m['match_code']}  •  ${fmtDate(m['start_at'])}, ${fmtTime(m['start_at'])}', style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Row(children: [Text('${context.tr('entry_fee')}: ', style: const TextStyle(fontSize: 12, color: AppColors.textDim)), CoinText(m['entry_fee'], size: 13)])),
          Expanded(child: Row(children: [Text('${context.tr('prize_pool')}: ', style: const TextStyle(fontSize: 12, color: AppColors.textDim)), CoinText(m['prize_pool'], size: 13)])),
        ]),
        const SizedBox(height: 10),
        SlotsBar(joined: toI(m['joined_count']), max: toI(m['max_slots'])),
      ]),
    );
  }
}
