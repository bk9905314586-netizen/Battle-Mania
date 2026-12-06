import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../tournaments/match_detail_screen.dart';

/// Upcoming / Ongoing / Completed selector
class ContestTabs extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const ContestTabs({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final tabs = {'upcoming': context.tr('upcoming'), 'ongoing': context.tr('ongoing'), 'completed': context.tr('completed')};
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        for (final e in tabs.entries)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(gradient: value == e.key ? AppColors.grad : null, borderRadius: BorderRadius.circular(11)),
                child: Center(child: Text(e.value, style: TextStyle(fontSize: 13, fontWeight: value == e.key ? FontWeight.w800 : FontWeight.w500, color: value == e.key ? Colors.white : AppColors.textDim))),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Matches the logged-in user has joined, for one tab. [limit] shows only the first few (used on Home).
class MyContestList extends StatefulWidget {
  final String tab;
  final int? limit;
  const MyContestList({super.key, required this.tab, this.limit});
  @override
  State<MyContestList> createState() => _MyContestListState();
}

class _MyContestListState extends State<MyContestList> {
  @override
  Widget build(BuildContext context) {
    return AsyncBody<List<Map<String, dynamic>>>(
      compact: true,
      load: () async => asList((await Api.get('contests/my.php', q: {'tab': widget.tab, 'limit': widget.limit ?? 30}))['items']),
      builder: (c, items) {
        if (items.isEmpty) return EmptyState(text: c.tr('no_contests_$tabKey'), icon: Icons.sports_esports_rounded);
        final list = widget.limit == null ? items : items.take(widget.limit!).toList();
        return Column(children: [for (final m in list) ContestCard(m: m)]);
      },
    );
  }

  String get tabKey => widget.tab;
}

class ContestCard extends StatelessWidget {
  final Map<String, dynamic> m;
  const ContestCard({super.key, required this.m});

  @override
  Widget build(BuildContext context) {
    final status = (m['status'] ?? '').toString();
    final res = m['result'] == null ? null : asMap(m['result']);
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      onTap: () => Navigator.of(context).push(slideRoute(MatchDetailScreen(matchId: toI(m['match_id'])))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Img(m['image_url']?.toString(), width: 64, height: 64, radius: 14, placeholder: Icons.sports_esports_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text((m['name'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              Text('${(m['tournament_name'] ?? '')}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
              const SizedBox(height: 4),
              Text('${context.tr('match_id')}: ${m['match_code']}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
            ]),
          ),
          StatusChip(status),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.event_rounded, size: 15, color: AppColors.textDim),
          const SizedBox(width: 4),
          Text(fmtDate(m['start_at']), style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 12),
          const Icon(Icons.schedule_rounded, size: 15, color: AppColors.textDim),
          const SizedBox(width: 4),
          Text(fmtTime(m['start_at']), style: const TextStyle(fontSize: 12)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _pill(context.tr('entry_fee'), CoinText(m['entry_fee'], size: 13)),
          const SizedBox(width: 8),
          _pill(context.tr('prize_pool'), CoinText(m['prize_pool'], size: 13)),
          const SizedBox(width: 8),
          _pill(context.tr('players'), Text('${m['joined_count']}/${m['max_slots']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.person_pin_rounded, size: 16, color: AppColors.blue),
          const SizedBox(width: 4),
          Expanded(child: Text('${m['in_game_name']}  •  ${context.tr('slot')} #${m['slot']}', style: const TextStyle(fontSize: 12, color: Colors.white70))),
        ]),
        if (res != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.green.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _res(context.tr('position'), res['position'] == null ? '-' : '#${res['position']}'),
              _res(context.tr('kills'), '${res['kills']}'),
              _res(context.tr('reward'), fmtCoins(res['reward'])),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlineBtn(
            label: context.tr('view_details'),
            icon: Icons.visibility_rounded,
            onPressed: () => Navigator.of(context).push(slideRoute(MatchDetailScreen(matchId: toI(m['match_id'])))),
          ),
        ),
      ]),
    );
  }

  Widget _pill(String label, Widget value) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
          child: Column(children: [
            Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textDim)),
            const SizedBox(height: 3),
            value,
          ]),
        ),
      );

  Widget _res(String label, String v) => Column(children: [
        Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.green)),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textDim)),
      ]);
}
