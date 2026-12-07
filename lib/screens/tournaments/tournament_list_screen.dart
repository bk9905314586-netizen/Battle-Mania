import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../contests/contest_widgets.dart';
import 'tournament_detail_screen.dart';

class TournamentListScreen extends StatefulWidget {
  final int categoryId;
  final String title;
  const TournamentListScreen({super.key, required this.categoryId, required this.title});
  @override
  State<TournamentListScreen> createState() => _TournamentListScreenState();
}

class _TournamentListScreenState extends State<TournamentListScreen> {
  String _status = 'upcoming';

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return AppScaffold(
      title: widget.title,
      body: Column(children: [
        const SizedBox(height: 6),
        ContestSegment(value: _status, onChanged: (v) => setState(() => _status = v)),
        const SizedBox(height: 14),
        Expanded(
          child: AsyncBody<List<Map<String, dynamic>>>(
            key: ValueKey(_status),
            load: () async => asList((await Api.get('tournaments/list.php', q: {'category_id': widget.categoryId, 'status': _status, 'limit': 50}))['items']),
            builder: (c, items) {
              if (items.isEmpty) return EmptyState(text: c.tr('no_tournaments'), icon: Icons.emoji_events_outlined);
              return ListView.builder(padding: const EdgeInsets.only(bottom: 30), itemCount: items.length, itemBuilder: (_, i) => FadeSlide(index: i, child: TournamentCard(t: items[i])));
            },
          ),
        ),
      ]),
    );
  }
}

class TournamentCard extends StatelessWidget {
  final Map<String, dynamic> t;
  const TournamentCard({super.key, required this.t});

  Widget _stat(String label, Widget v) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: const Color(0xFFF1F7FF), borderRadius: BorderRadius.circular(16)),
          child: Column(children: [Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.dim, fontWeight: FontWeight.w600)), const SizedBox(height: 5), v]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: EdgeInsets.zero,
      radius: 28,
      shadow: AppColors.shadow,
      onTap: () => Navigator.of(context).push(slideRoute(TournamentDetailScreen(id: toI(t['id'])))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          Img(t['image_url']?.toString(), width: double.infinity, height: 150, radius: 28, placeholder: Icons.emoji_events_rounded),
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: LinearGradient(colors: [Colors.black.withOpacity(0.05), Colors.black.withOpacity(0.72)], begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
          Positioned(top: 12, left: 12, child: Badge2((t['game_mode'] ?? '').toString().replaceAll('_', ' ').toUpperCase(), color: AppColors.blue, solid: true)),
          Positioned(top: 12, right: 12, child: StatusChip((t['status'] ?? '').toString())),
          Positioned(left: 16, right: 16, bottom: 12, child: Text((t['name'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white))),
        ]),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              _stat(context.tr('prize_pool'), CoinText(t['total_prize_pool'], size: 14)),
              const SizedBox(width: 8),
              _stat(context.tr('entry_fee'), toD(t['entry_fee']) > 0 ? CoinText(t['entry_fee'], size: 14) : Text(context.tr('free'), style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.green))),
              const SizedBox(width: 8),
              _stat(context.tr('per_kill'), CoinText(t['per_kill_reward'], size: 14)),
            ]),
            const SizedBox(height: 14),
            SlotsBar(joined: toI(t['joined_slots']), max: toI(t['total_slots'])),
            const SizedBox(height: 12),
            Row(children: [
              const Icon(Icons.event_rounded, size: 16, color: AppColors.blue),
              const SizedBox(width: 5),
              Text('${fmtDate(t['start_at'])}  ${fmtTime(t['start_at'])}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const Spacer(),
              Badge2('${t['match_count']} ${context.tr('matches')}', color: AppColors.blue, icon: Icons.sports_esports_rounded),
            ]),
          ]),
        ),
      ]),
    );
  }
}
