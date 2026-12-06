import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('my_stats'))),
      body: AsyncBody<Map<String, dynamic>>(
        load: () => Api.get('profile/stats.php'),
        builder: (c, d) {
          final periods = asMap(d['periods']);
          final recent = asList(d['recent_results']);
          Widget tile(String l, String v, IconData i, Color col) => Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  child: Column(children: [Icon(i, color: col), const SizedBox(height: 6), Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)), Text(l, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: AppColors.textDim))]),
                ),
              );
          return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
            Row(children: [
              tile(c.tr('matches_played'), '${d['total_matches']}', Icons.sports_esports_rounded, AppColors.blue),
              const SizedBox(width: 8),
              tile(c.tr('matches_won'), '${d['total_wins']}', Icons.emoji_events_rounded, AppColors.gold),
              const SizedBox(width: 8),
              tile(c.tr('kills'), '${d['total_kills']}', Icons.gps_fixed_rounded, AppColors.red),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              tile(c.tr('winning_coins'), fmtCoins(d['total_winning_coins']), Icons.monetization_on_rounded, AppColors.green),
              const SizedBox(width: 8),
              tile(c.tr('win_percent'), '${d['win_percentage']}%', Icons.percent_rounded, AppColors.purple),
            ]),
            SectionTitle(c.tr('period_stats')),
            GlassCard(
              child: Table(columnWidths: const {0: FlexColumnWidth(1.4)}, children: [
                TableRow(children: [for (final h in ['', c.tr('coins'), c.tr('kills'), c.tr('matches'), c.tr('wins')]) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(h, style: const TextStyle(color: AppColors.textDim, fontSize: 11)))]),
                for (final p in ['daily', 'weekly', 'monthly', 'all_time'])
                  TableRow(children: [
                    Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(c.tr('p_$p'), style: const TextStyle(fontWeight: FontWeight.w700))),
                    Text(fmtCoins(asMap(periods[p])['winning_coins'])),
                    Text('${asMap(periods[p])['kills']}'),
                    Text('${asMap(periods[p])['matches']}'),
                    Text('${asMap(periods[p])['wins']}'),
                  ]),
              ]),
            ),
            SectionTitle(c.tr('recent_results')),
            if (recent.isEmpty) EmptyState(text: c.tr('no_results'), icon: Icons.emoji_events_outlined),
            for (final r in recent)
              GlassCard(
                margin: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(gradient: AppColors.grad, shape: BoxShape.circle), child: Text(r['position'] == null ? '-' : '#${r['position']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text((r['match_name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700)), Text('${r['kills']} ${c.tr('kills')}  •  ${fmtDate(r['date'])}', style: const TextStyle(fontSize: 11.5, color: AppColors.textDim))])),
                  CoinText(r['reward'], size: 14, color: AppColors.green),
                ]),
              ),
          ]);
        },
      ),
    );
  }
}
