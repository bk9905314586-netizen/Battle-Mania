import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../contests/contest_widgets.dart';
import '../contests/join_flow.dart';

class MatchDetailScreen extends StatefulWidget {
  final int matchId;
  const MatchDetailScreen({super.key, required this.matchId});
  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  Map<String, dynamic>? _m;
  String? _error;
  bool _loading = true;
  String _tab = 'info';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _m == null;
      _error = null;
    });
    try {
      final d = await Api.get('matches/details.php', q: {'id': widget.matchId});
      if (!mounted) return;
      setState(() {
        _m = asMap(d['match']);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.text;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return AppScaffold(
      title: context.tr('match_details'),
      bottom: _m == null ? null : _bottomBar(context, _m!),
      body: _loading
          ? const SkeletonList(count: 3, height: 150)
          : _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : _content(context, _m!),
    );
  }

  Widget _bottomBar(BuildContext context, Map<String, dynamic> m) {
    final joined = m['is_joined'] == true;
    final status = (m['status'] ?? '').toString();
    final avail = toI(m['available_slots']);
    final live = (m['live_url'] ?? '').toString();
    Widget main;
    if (joined) {
      main = SoftButton(label: context.tr('already_joined'), icon: Icons.check_circle_rounded, color: AppColors.green, height: 54, onPressed: null);
    } else if (status == 'upcoming' && avail > 0) {
      main = GradientButton(
        label: toD(m['entry_fee']) > 0 ? '${context.tr('join_now')} • ${fmtCoins(m['entry_fee'])} ${context.tr('coins')}' : context.tr('join_now'),
        icon: Icons.bolt_rounded,
        onPressed: () async {
          final ok = await joinMatchFlow(context, m);
          if (ok) _load();
        },
      );
    } else if (status == 'upcoming') {
      main = SoftButton(label: context.tr('match_full'), icon: Icons.block_rounded, color: AppColors.red, height: 54, onPressed: null);
    } else {
      main = GradientButton(label: context.tr('joining_closed'), icon: Icons.lock_rounded, onPressed: null);
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28)), boxShadow: [BoxShadow(color: Color(0x222F8CFF), blurRadius: 24, offset: Offset(0, -6))]),
      child: SafeArea(
        top: false,
        child: Row(children: [
          Expanded(flex: 3, child: main),
          if (live.isNotEmpty && status != 'upcoming') ...[const SizedBox(width: 10), Expanded(flex: 2, child: SoftButton(label: context.tr('watch_live'), icon: Icons.play_circle_fill_rounded, color: AppColors.red, height: 54, onPressed: () => openLink(live)))],
        ]),
      ),
    );
  }

  Widget _content(BuildContext context, Map<String, dynamic> m) {
    final approved = m['results_approved'] == true;
    final tabs = <String, String>{'info': 'tab_info', 'prizes': 'tab_prizes', 'players': 'tab_players', if (approved) 'winners': 'tab_winners'};
    if (!tabs.containsKey(_tab)) _tab = 'info';
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
        FadeSlide(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Stack(children: [
              Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: AppColors.shadow), child: Img(m['image_url']?.toString(), width: double.infinity, height: 180, radius: 28)),
              Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: LinearGradient(colors: [Colors.black.withOpacity(0.05), Colors.black.withOpacity(0.78)], begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
              Positioned(top: 12, left: 12, child: StatusChip((m['status'] ?? '').toString())),
              Positioned(top: 12, right: 12, child: m['is_joined'] == true ? Badge2(context.tr('joined_badge'), color: AppColors.green, icon: Icons.check_circle_rounded, solid: true) : Badge2(context.tr('not_joined'), color: const Color(0xFF64748B), solid: true)),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text((m['name'] ?? '').toString(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
                  Text('${m['tournament_name'] ?? ''}  •  ${context.tr('match_id')}: ${m['match_code']}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: AppColors.shadowSm),
          child: Row(children: [
            for (final e in tabs.entries)
              Expanded(
                child: Pressable(
                  onTap: () => setState(() => _tab = e.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(gradient: _tab == e.key ? AppColors.grad : null, borderRadius: BorderRadius.circular(18)),
                    child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(context.tr(e.value), style: TextStyle(fontSize: 12.5, fontWeight: _tab == e.key ? FontWeight.w900 : FontWeight.w600, color: _tab == e.key ? Colors.white : AppColors.dim)))),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(
            key: ValueKey(_tab),
            child: _tab == 'info' ? _info(context, m) : _tab == 'prizes' ? _prizes(context, m) : _tab == 'players' ? _players(context, m) : _winners(context, m),
          ),
        ),
      ]),
    );
  }

  Widget _info(BuildContext context, Map<String, dynamic> m) {
    final rules = (m['rules'] ?? '').toString();
    final res = m['my_result'] == null ? null : asMap(m['my_result']);
    Widget big(String l, String v) => Column(children: [Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: AppColors.green)), Text(l, style: const TextStyle(fontSize: 11, color: AppColors.dim))]);
    return Column(children: [
      _roomCard(context, m),
      AppCard(
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Column(children: [
          InfoRow(context.tr('start'), fmtDateTime(m['start_at'])),
          InfoRow(context.tr('game_mode'), (m['game_mode'] ?? '').toString().replaceAll('_', ' ').toUpperCase()),
          InfoRow(context.tr('entry_fee'), '', trailing: CoinText(m['entry_fee'])),
          InfoRow(context.tr('prize_pool'), '', trailing: CoinText(m['prize_pool'])),
          InfoRow(context.tr('per_kill'), '', trailing: CoinText(m['per_kill_reward'])),
          const SizedBox(height: 10),
          SlotsBar(joined: toI(m['joined_count']), max: toI(m['max_slots'])),
        ]),
      ),
      if (res != null)
        AppCard(
          margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          gradient: LinearGradient(colors: [AppColors.green.withOpacity(0.18), AppColors.green.withOpacity(0.06)]),
          child: Column(children: [
            Text(context.tr('my_result'), style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [big(context.tr('position'), res['position'] == null ? '-' : '#${res['position']}'), big(context.tr('kills'), '${res['kills']}'), big(context.tr('total_reward'), fmtCoins(res['total_reward']))]),
          ]),
        ),
      if (rules.isNotEmpty) ...[SectionTitle(context.tr('rules')), AppCard(margin: const EdgeInsets.symmetric(horizontal: 16), child: SizedBox(width: double.infinity, child: Text(rules, style: const TextStyle(color: AppColors.dim, height: 1.55))))],
    ]);
  }

  Widget _roomCard(BuildContext context, Map<String, dynamic> m) {
    final visible = m['room_visible'] == true;
    final joined = m['is_joined'] == true;
    Widget copyRow(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13))),
            Text(value.isEmpty ? '-' : value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Colors.white)),
            const SizedBox(width: 6),
            if (value.isNotEmpty) Pressable(onTap: () => copyText(context, value), child: Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), shape: BoxShape.circle), child: const Icon(Icons.copy_rounded, size: 16, color: Colors.white))),
          ]),
        );
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      gradient: visible ? AppColors.darkGrad : null,
      color: Colors.white,
      child: visible
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [const Icon(Icons.vpn_key_rounded, size: 18, color: Colors.white), const SizedBox(width: 8), Text(context.tr('room_details'), style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white))]),
              const SizedBox(height: 8),
              copyRow(context.tr('room_id'), (m['room_id'] ?? '').toString()),
              copyRow(context.tr('room_password'), (m['room_password'] ?? '').toString()),
            ])
          : Row(children: [
              Container(width: 46, height: 46, decoration: BoxDecoration(color: AppColors.orange.withOpacity(0.14), shape: BoxShape.circle), child: const Icon(Icons.lock_rounded, color: AppColors.orange)),
              const SizedBox(width: 12),
              Expanded(child: Text(!joined ? context.tr('room_join_first') : (m['room_release_at'] != null ? '${context.tr('room_at')} ${fmtDateTime(m['room_release_at'])}' : context.tr('room_soon')), style: const TextStyle(color: AppColors.dim, height: 1.4))),
            ]),
    );
  }

  Widget _prizes(BuildContext context, Map<String, dynamic> m) {
    final prizes = asList(m['prizes']);
    final details = (m['prize_details'] ?? '').toString().trim();
    return Column(children: [
      if (details.isNotEmpty)
        AppCard(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          gradient: LinearGradient(colors: [AppColors.gold.withOpacity(0.2), AppColors.gold.withOpacity(0.07)]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.emoji_events_rounded, color: AppColors.orange), const SizedBox(width: 8), Text(context.tr('winner_details'), style: const TextStyle(fontWeight: FontWeight.w900))]),
            const SizedBox(height: 8),
            Text(details, style: const TextStyle(height: 1.55, fontWeight: FontWeight.w600)),
          ]),
        ),
      AppCard(
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Column(children: [
          Row(children: [Expanded(child: Text(context.tr('prize_distribution'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15))), CoinText(m['prize_pool'])]),
          const SizedBox(height: 6),
          if (prizes.isEmpty) Padding(padding: const EdgeInsets.all(14), child: Text(context.tr('prizes_soon'), style: const TextStyle(color: AppColors.dim))),
          for (final p in prizes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                Container(width: 38, height: 38, alignment: Alignment.center, decoration: BoxDecoration(gradient: toI(p['position']) <= 3 ? AppColors.goldGrad : AppColors.grad, shape: BoxShape.circle), child: Text('${p['position']}', style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white))),
                const SizedBox(width: 12),
                Expanded(child: Text((p['label'] ?? '').toString().isEmpty ? '${context.tr('position')} #${p['position']}' : p['label'].toString(), style: const TextStyle(fontWeight: FontWeight.w700))),
                CoinText(p['reward'], size: 15),
              ]),
            ),
          if (toD(m['per_kill_reward']) > 0) ...[
            const Divider(height: 22, color: AppColors.line),
            Row(children: [const Icon(Icons.gps_fixed_rounded, size: 20, color: AppColors.red), const SizedBox(width: 10), Expanded(child: Text(context.tr('per_kill'), style: const TextStyle(fontWeight: FontWeight.w700))), CoinText(m['per_kill_reward'], size: 15)]),
          ],
        ]),
      ),
    ]);
  }

  Widget _players(BuildContext context, Map<String, dynamic> m) {
    final players = asList(m['players']);
    if (players.isEmpty) return EmptyState(text: context.tr('no_players'), icon: Icons.groups_rounded);
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        Row(children: [Expanded(child: Text(context.tr('joined_players'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15))), Badge2('${players.length}', icon: Icons.groups_rounded)]),
        const SizedBox(height: 8),
        for (final p in players)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Container(width: 34, height: 34, alignment: Alignment.center, decoration: const BoxDecoration(color: Color(0xFFEAF3FF), shape: BoxShape.circle), child: Text('${p['slot']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: AppColors.blue))),
              const SizedBox(width: 12),
              Expanded(child: Text((p['in_game_name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700))),
              Text('@${p['username']}', style: const TextStyle(color: AppColors.dim, fontSize: 12)),
            ]),
          ),
      ]),
    );
  }

  Widget _winners(BuildContext context, Map<String, dynamic> m) {
    final w = asList(m['winners']);
    if (w.isEmpty) return EmptyState(text: context.tr('no_winners'), icon: Icons.emoji_events_outlined);
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        for (final r in w)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(gradient: (r['position'] != null && toI(r['position']) <= 3) ? AppColors.goldGrad : AppColors.grad, shape: BoxShape.circle), child: Text(r['position'] == null ? '-' : '${r['position']}', style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text((r['in_game_name'] ?? r['username'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w800)), Text('@${r['username']}  •  ${r['kills']} ${context.tr('kills')}', style: const TextStyle(color: AppColors.dim, fontSize: 12))])),
              CoinText(r['reward'], size: 15, color: AppColors.green),
            ]),
          ),
      ]),
    );
  }
}
