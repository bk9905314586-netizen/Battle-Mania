import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../tournaments/match_detail_screen.dart';
import 'join_flow.dart';

Future<void> openLink(String? url) async {
  if (url == null || url.isEmpty) return;
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
}

/// Upcoming / Ongoing / Completed selector
class ContestSegment extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const ContestSegment({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final tabs = {'upcoming': context.tr('upcoming'), 'ongoing': context.tr('ongoing'), 'completed': context.tr('completed')};
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: AppColors.shadowSm),
      child: Row(children: [
        for (final e in tabs.entries)
          Expanded(
            child: Pressable(
              onTap: () => onChanged(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(gradient: value == e.key ? AppColors.grad : null, borderRadius: BorderRadius.circular(18)),
                child: Center(child: Text(e.value, style: TextStyle(fontSize: 13, fontWeight: value == e.key ? FontWeight.w900 : FontWeight.w600, color: value == e.key ? Colors.white : AppColors.dim))),
              ),
            ),
          ),
      ]),
    );
  }
}

class ScopeChips extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const ScopeChips({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget chip(String k, String label, IconData icon) {
      final sel = value == k;
      return Pressable(
        onTap: () => onChanged(k),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(color: sel ? AppColors.blue.withOpacity(0.14) : Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: sel ? AppColors.blue : AppColors.line)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: sel ? AppColors.blue : AppColors.dim),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: sel ? AppColors.blue : AppColors.dim)),
          ]),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(children: [chip('mine', context.tr('scope_mine'), Icons.person_rounded), chip('all', context.tr('scope_all'), Icons.public_rounded)]),
    );
  }
}

/// List of matches for one tab. scope: mine | all
class ContestFeed extends StatefulWidget {
  final String tab;
  final String scope;
  const ContestFeed({super.key, required this.tab, required this.scope});
  @override
  State<ContestFeed> createState() => _ContestFeedState();
}

class _ContestFeedState extends State<ContestFeed> {
  final GlobalKey<AsyncBodyState<List<Map<String, dynamic>>>> _k = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return AsyncBody<List<Map<String, dynamic>>>(
      key: _k,
      load: () async => asList((await Api.get('contests/list.php', q: {'tab': widget.tab, 'scope': widget.scope, 'limit': 40}))['items']),
      builder: (c, items) {
        if (items.isEmpty) return EmptyState(text: c.tr('no_contests_${widget.scope}'), icon: Icons.sports_esports_rounded);
        return Column(children: [
          for (int i = 0; i < items.length; i++) FadeSlide(index: i, child: MatchCard(m: items[i], onChanged: () => _k.currentState?.reload())),
        ]);
      },
    );
  }
}

/// Premium match card used everywhere.
class MatchCard extends StatelessWidget {
  final Map<String, dynamic> m;
  final VoidCallback? onChanged;
  const MatchCard({super.key, required this.m, this.onChanged});

  Widget _tile(String label, Widget v) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(color: const Color(0xFFF1F7FF), borderRadius: BorderRadius.circular(16)),
          child: Column(children: [Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.dim, fontWeight: FontWeight.w600)), const SizedBox(height: 5), v]),
        ),
      );

  Widget _copyRow(BuildContext context, String label, String value) => Row(children: [
        Text('$label: ', style: const TextStyle(color: AppColors.dim, fontSize: 12.5)),
        Expanded(child: Text(value.isEmpty ? '-' : value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.6))),
        if (value.isNotEmpty) Pressable(onTap: () => copyText(context, value), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.copy_rounded, size: 18, color: AppColors.blue))),
      ]);

  @override
  Widget build(BuildContext context) {
    final status = (m['status'] ?? '').toString();
    final joined = m['is_joined'] == true;
    final res = m['result'] == null ? null : asMap(m['result']);
    final live = (m['live_url'] ?? '').toString();
    final avail = toI(m['available_slots']);
    final upcoming = status == 'upcoming';
    final completed = status == 'completed' || status == 'cancelled';

    Widget mainBtn;
    if (upcoming && joined) {
      mainBtn = SoftButton(label: context.tr('joined_badge'), icon: Icons.check_circle_rounded, color: AppColors.green, onPressed: null);
    } else if (upcoming && avail > 0) {
      mainBtn = GradientButton(
        label: toD(m['entry_fee']) > 0 ? '${context.tr('join_now')} • ${fmtCoins(m['entry_fee'])}' : context.tr('join_now'),
        icon: Icons.bolt_rounded,
        height: 48,
        onPressed: () async {
          final ok = await joinMatchFlow(context, m);
          if (ok) onChanged?.call();
        },
      );
    } else if (upcoming) {
      mainBtn = SoftButton(label: context.tr('match_full'), icon: Icons.block_rounded, color: AppColors.red, onPressed: null);
    } else if (!completed) {
      mainBtn = GradientButton(label: context.tr('joining_closed'), icon: Icons.lock_rounded, height: 48, onPressed: null); // ongoing: join disabled
    } else {
      mainBtn = SoftButton(label: context.tr('view_details'), icon: Icons.visibility_rounded, onPressed: () => _open(context));
    }

    return AppCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: EdgeInsets.zero,
      radius: 28,
      onTap: () => _open(context),
      shadow: AppColors.shadow,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          Img(m['image_url']?.toString(), width: double.infinity, height: 136, radius: 28),
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: LinearGradient(colors: [Colors.black.withOpacity(0.05), Colors.black.withOpacity(0.7)], begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
          Positioned(top: 12, left: 12, child: StatusChip(status)),
          Positioned(
            top: 12,
            right: 12,
            child: joined
                ? Badge2(context.tr('joined_badge'), color: AppColors.green, icon: Icons.check_circle_rounded, solid: true)
                : Badge2(context.tr('not_joined'), color: const Color(0xFF64748B), solid: true),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text((m['name'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
              Text('${m['tournament_name'] ?? ''}  •  ${context.tr('match_id')}: ${m['match_code']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.event_rounded, size: 16, color: AppColors.blue),
              const SizedBox(width: 5),
              Text(fmtDate(m['start_at']), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(width: 14),
              const Icon(Icons.schedule_rounded, size: 16, color: AppColors.blue),
              const SizedBox(width: 5),
              Text(fmtTime(m['start_at']), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _tile(context.tr('prize_pool'), CoinText(m['prize_pool'], size: 14)),
              const SizedBox(width: 8),
              _tile(context.tr('entry_fee'), toD(m['entry_fee']) > 0 ? CoinText(m['entry_fee'], size: 14) : Text(context.tr('free'), style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.green))),
              const SizedBox(width: 8),
              _tile(context.tr('per_kill'), CoinText(m['per_kill_reward'], size: 14)),
            ]),
            if (!completed) ...[const SizedBox(height: 14), SlotsBar(joined: toI(m['joined_count']), max: toI(m['max_slots']))],
            if (joined && m['room_visible'] == true) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.blue.withOpacity(0.12), AppColors.sky.withOpacity(0.1)]), borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.blue.withOpacity(0.25))),
                child: Column(children: [
                  Row(children: [const Icon(Icons.vpn_key_rounded, size: 16, color: AppColors.blue), const SizedBox(width: 6), Text(context.tr('room_details'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13))]),
                  const SizedBox(height: 8),
                  _copyRow(context, context.tr('room_id'), (m['room_id'] ?? '').toString()),
                  _copyRow(context, context.tr('room_password'), (m['room_password'] ?? '').toString()),
                ]),
              ),
            ] else if (joined && upcoming) ...[
              const SizedBox(height: 12),
              Row(children: [
                const Icon(Icons.lock_clock_rounded, size: 16, color: AppColors.orange),
                const SizedBox(width: 6),
                Expanded(child: Text(m['room_release_at'] != null ? '${context.tr('room_at')} ${fmtDateTime(m['room_release_at'])}' : context.tr('room_soon'), style: const TextStyle(fontSize: 12, color: AppColors.dim))),
              ]),
            ],
            if (joined && (m['in_game_name'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(children: [const Icon(Icons.person_pin_rounded, size: 16, color: AppColors.blue), const SizedBox(width: 6), Expanded(child: Text('${m['in_game_name']}  •  ${context.tr('slot')} #${m['slot']}', style: const TextStyle(fontSize: 12.5, color: AppColors.dim)))]),
            ],
            if (res != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.green.withOpacity(0.16), AppColors.green.withOpacity(0.06)]), borderRadius: BorderRadius.circular(18)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _res(context.tr('position'), res['position'] == null ? '-' : '#${res['position']}'),
                  _res(context.tr('kills'), '${res['kills']}'),
                  _res(context.tr('you_won'), fmtCoins(res['reward'])),
                ]),
              ),
            ],
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: mainBtn),
              if (live.isNotEmpty && !upcoming) ...[const SizedBox(width: 10), Expanded(child: SoftButton(label: context.tr('watch_live'), icon: Icons.play_circle_fill_rounded, color: AppColors.red, height: 48, onPressed: () => openLink(live)))],
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _res(String l, String v) => Column(children: [Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppColors.green)), Text(l, style: const TextStyle(fontSize: 11, color: AppColors.dim))]);

  Future<void> _open(BuildContext context) async {
    await Navigator.of(context).push(slideRoute(MatchDetailScreen(matchId: toI(m['id']))));
    onChanged?.call();
  }
}

/// Opened from Home: one list per button (Upcoming / Ongoing / Completed)
class ContestListScreen extends StatefulWidget {
  final String tab;
  const ContestListScreen({super.key, required this.tab});
  @override
  State<ContestListScreen> createState() => _ContestListScreenState();
}

class _ContestListScreenState extends State<ContestListScreen> {
  late String _scope = widget.tab == 'completed' ? 'all' : 'mine';
  int _reload = 0;

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return AppScaffold(
      title: context.tr(widget.tab),
      body: Column(children: [
        ScopeChips(value: _scope, onChanged: (v) => setState(() => _scope = v)),
        const SizedBox(height: 8),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              setState(() => _reload++);
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(top: 8, bottom: 30), children: [ContestFeed(key: ValueKey('${widget.tab}$_scope$_reload'), tab: widget.tab, scope: _scope)]),
          ),
        ),
      ]),
    );
  }
}

/// Bottom navigation "My Contest" tab
class MyContestsTab extends StatefulWidget {
  const MyContestsTab({super.key});
  @override
  State<MyContestsTab> createState() => _MyContestsTabState();
}

class _MyContestsTabState extends State<MyContestsTab> {
  String _tab = 'upcoming';
  String _scope = 'mine';
  int _reload = 0;

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 14), child: Row(children: [Text(context.tr('my_contest'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))])),
        ContestSegment(
          value: _tab,
          onChanged: (v) => setState(() {
            _tab = v;
            _scope = v == 'completed' ? 'all' : 'mine';
          }),
        ),
        ScopeChips(value: _scope, onChanged: (v) => setState(() => _scope = v)),
        const SizedBox(height: 8),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              setState(() => _reload++);
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(top: 8, bottom: 120), children: [ContestFeed(key: ValueKey('$_tab$_scope$_reload'), tab: _tab, scope: _scope)]),
          ),
        ),
      ]),
    );
  }
}
