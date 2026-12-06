import 'package:flutter/material.dart';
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
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        ContestTabs(value: _status, onChanged: (v) => setState(() => _status = v)),
        const SizedBox(height: 10),
        Expanded(
          child: AsyncBody<List<Map<String, dynamic>>>(
            key: ValueKey(_status),
            load: () async => asList((await Api.get('tournaments/list.php', q: {'category_id': widget.categoryId, 'status': _status, 'limit': 50}))['items']),
            builder: (c, items) {
              if (items.isEmpty) return EmptyState(text: c.tr('no_tournaments'), icon: Icons.emoji_events_outlined);
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: items.length,
                itemBuilder: (_, i) => TournamentCard(t: items[i]),
              );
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

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.08))),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: GestureDetector(
          onTap: () => Navigator.of(context).push(slideRoute(TournamentDetailScreen(id: toI(t['id'])))),
          behavior: HitTestBehavior.opaque,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              Img(t['image_url']?.toString(), width: double.infinity, height: 150, radius: 0, placeholder: Icons.emoji_events_rounded),
              Positioned.fill(child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Colors.black.withOpacity(0.75)], begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
              Positioned(top: 10, left: 10, child: _tag((t['game_mode'] ?? '').toString().replaceAll('_', ' ').toUpperCase())),
              Positioned(top: 10, right: 10, child: StatusChip((t['status'] ?? '').toString())),
              Positioned(left: 14, right: 14, bottom: 10, child: Text((t['name'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
            ]),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                Row(children: [
                  _stat(context.tr('prize_pool'), CoinText(t['total_prize_pool'], size: 14)),
                  _stat(context.tr('entry_fee'), CoinText(t['entry_fee'], size: 14)),
                  _stat(context.tr('per_kill'), CoinText(t['per_kill_reward'], size: 14)),
                ]),
                const SizedBox(height: 12),
                SlotsBar(joined: toI(t['joined_slots']), max: toI(t['total_slots'])),
                const SizedBox(height: 10),
                Row(children: [
                  const Icon(Icons.event_rounded, size: 15, color: AppColors.textDim),
                  const SizedBox(width: 4),
                  Text('${fmtDate(t['start_at'])}  ${fmtTime(t['start_at'])}', style: const TextStyle(fontSize: 12)),
                  const Spacer(),
                  Text('${t['match_count']} ${context.tr('matches')}', style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _tag(String s) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(gradient: AppColors.grad, borderRadius: BorderRadius.circular(99)),
        child: Text(s, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
      );

  Widget _stat(String label, Widget v) => Expanded(
        child: Column(children: [Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textDim)), const SizedBox(height: 4), v]),
      );
}
