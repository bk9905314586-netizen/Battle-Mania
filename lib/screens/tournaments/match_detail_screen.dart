import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../wallet/deposit_screen.dart';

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
  bool _allPlayers = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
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

  Future<void> _join() async {
    final m = _m!;
    final auth = context.read<AuthProvider>();
    final ign = TextEditingController(text: (auth.user?['free_fire_name'] ?? '').toString());
    final fee = toD(m['entry_fee']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(L.t('join_match')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((m['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          InfoRow(L.t('entry_fee'), '${fmtCoins(fee)} ${L.t('coins')}'),
          InfoRow(L.t('your_balance'), '${fmtCoins(auth.balance)} ${L.t('coins')}'),
          const SizedBox(height: 10),
          TextField(
            controller: ign,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(labelText: L.t('ingame_name'), filled: true, fillColor: Colors.white10, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(L.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(fee > 0 ? '${L.t('pay')} ${fmtCoins(fee)}' : L.t('join'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final name = ign.text.trim();
    if (name.isEmpty) {
      toast(context, L.t('enter_ingame_name'), error: true);
      return;
    }
    try {
      final d = await withLoader(context, () => Api.post('matches/join.php', {'match_id': widget.matchId, 'in_game_name': name}));
      if (!mounted) return;
      auth.setBalance(toD(d['wallet_balance']));
      toast(context, L.t('joined_success'));
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'insufficient_balance') {
        showDialog(
          context: context,
          builder: (c) => AlertDialog(
            backgroundColor: AppColors.card,
            title: Text(L.t('not_enough_coins')),
            content: Text(L.t('add_coins_msg'), style: const TextStyle(color: AppColors.textDim)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: Text(L.t('cancel'))),
              TextButton(
                onPressed: () {
                  Navigator.pop(c);
                  Navigator.of(context).push(slideRoute(const DepositScreen()));
                },
                child: Text(L.t('add_coins')),
              ),
            ],
          ),
        );
      } else {
        toast(context, e.text, error: true);
        _load();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('match_details'))),
      body: _loading
          ? const Center(child: RotatingLogo(size: 60))
          : _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : _content(_m!),
      bottomNavigationBar: (_m == null) ? null : _bottom(_m!),
    );
  }

  Widget? _bottom(Map<String, dynamic> m) {
    final joined = m['is_joined'] == true;
    final status = (m['status'] ?? '').toString();
    final avail = toI(m['available_slots']);
    String? msg;
    if (joined) {
      msg = context.tr('already_joined');
    } else if (status != 'upcoming') {
      msg = context.tr('joining_closed');
    } else if (avail <= 0) {
      msg = context.tr('match_full');
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: msg != null
            ? Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(14)),
                child: Text(msg, style: TextStyle(fontWeight: FontWeight.w800, color: joined ? AppColors.green : AppColors.textDim)),
              )
            : GradientButton(
                label: toD(m['entry_fee']) > 0 ? '${context.tr('join_now')} • ${fmtCoins(m['entry_fee'])} ${context.tr('coins')}' : context.tr('join_now'),
                icon: Icons.sports_esports_rounded,
                onPressed: _join,
              ),
      ),
    );
  }

  Widget _content(Map<String, dynamic> m) {
    final prizes = asList(m['prizes']);
    final players = asList(m['players']);
    final rules = (m['rules'] ?? '').toString();
    final shown = _allPlayers ? players : players.take(8).toList();
    final res = m['my_result'] == null ? null : asMap(m['my_result']);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.only(bottom: 20), children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Stack(children: [
            Img(m['image_url']?.toString(), width: double.infinity, height: 170, radius: 20, placeholder: Icons.sports_esports_rounded),
            Positioned.fill(child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: LinearGradient(colors: [Colors.transparent, Colors.black.withOpacity(0.85)], begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
            Positioned(top: 10, right: 10, child: StatusChip((m['status'] ?? '').toString())),
            Positioned(left: 14, right: 14, bottom: 12, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text((m['name'] ?? '').toString(), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
              Text('${(m['tournament_name'] ?? '')}  •  ${context.tr('match_id')}: ${m['match_code']}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ])),
          ]),
        ),
        GlassCard(
          margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(children: [
            InfoRow(context.tr('start'), fmtDateTime(m['start_at'])),
            InfoRow(context.tr('entry_fee'), '${fmtCoins(m['entry_fee'])} ${context.tr('coins')}'),
            InfoRow(context.tr('prize_pool'), '${fmtCoins(m['prize_pool'])} ${context.tr('coins')}'),
            InfoRow(context.tr('per_kill'), '${fmtCoins(m['per_kill_reward'])} ${context.tr('coins')}'),
            InfoRow(context.tr('game_mode'), (m['game_mode'] ?? '').toString().replaceAll('_', ' ').toUpperCase()),
            const SizedBox(height: 8),
            SlotsBar(joined: toI(m['joined_count']), max: toI(m['max_slots'])),
          ]),
        ),
        _roomCard(m),
        if (res != null) ...[
          SectionTitle(context.tr('my_result')),
          GlassCard(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            gradient: LinearGradient(colors: [AppColors.green.withOpacity(0.2), AppColors.blue.withOpacity(0.1)]),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _big(context.tr('position'), res['position'] == null ? '-' : '#${res['position']}'),
                _big(context.tr('kills'), '${res['kills']}'),
                _big(context.tr('total_reward'), fmtCoins(res['total_reward'])),
              ]),
              const SizedBox(height: 8),
              Text('${context.tr('prize')}: ${fmtCoins(res['position_reward'])}  •  ${context.tr('kill_reward')}: ${fmtCoins(res['kill_reward'])}  •  ${context.tr('bonus')}: ${fmtCoins(res['bonus_reward'])}', style: const TextStyle(fontSize: 11, color: AppColors.textDim)),
            ]),
          ),
        ],
        SectionTitle(context.tr('prize_distribution')),
        if (prizes.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(context.tr('prizes_soon'), style: const TextStyle(color: AppColors.textDim)))
        else
          GlassCard(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: [
              for (final p in prizes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Container(width: 34, height: 34, alignment: Alignment.center, decoration: BoxDecoration(gradient: toI(p['position']) <= 3 ? AppColors.goldGrad : AppColors.grad, shape: BoxShape.circle), child: Text('${p['position']}', style: const TextStyle(fontWeight: FontWeight.w900))),
                    const SizedBox(width: 12),
                    Expanded(child: Text((p['label'] ?? '').toString().isEmpty ? '${context.tr('position')} #${p['position']}' : p['label'].toString())),
                    CoinText(p['reward'], size: 14),
                  ]),
                ),
            ]),
          ),
        if (rules.isNotEmpty) ...[SectionTitle(context.tr('rules')), GlassCard(margin: const EdgeInsets.symmetric(horizontal: 16), child: SizedBox(width: double.infinity, child: Text(rules, style: const TextStyle(color: Colors.white70, height: 1.5))))],
        SectionTitle(context.tr('joined_players')),
        if (players.isEmpty)
          EmptyState(text: context.tr('no_players'), icon: Icons.groups_rounded)
        else
          GlassCard(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: [
              for (final p in shown)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Text('#${p['slot']}', style: const TextStyle(color: AppColors.textDim, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 10),
                    Expanded(child: Text((p['in_game_name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w600))),
                    Text('@${p['username']}', style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                  ]),
                ),
              if (players.length > 8) TextButton(onPressed: () => setState(() => _allPlayers = !_allPlayers), child: Text(_allPlayers ? context.tr('show_less') : '${context.tr('show_all')} (${players.length})')),
            ]),
          ),
      ]),
    );
  }

  Widget _big(String l, String v) => Column(children: [
        Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: AppColors.green)),
        Text(l, style: const TextStyle(fontSize: 11, color: AppColors.textDim)),
      ]);

  Widget _roomCard(Map<String, dynamic> m) {
    final visible = m['room_visible'] == true;
    final joined = m['is_joined'] == true;
    final release = m['room_release_at'];
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      gradient: LinearGradient(colors: [AppColors.purple.withOpacity(0.22), AppColors.blue.withOpacity(0.12)]),
      child: visible
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [const Icon(Icons.vpn_key_rounded, size: 18, color: AppColors.gold), const SizedBox(width: 8), Text(context.tr('room_details'), style: const TextStyle(fontWeight: FontWeight.w800))]),
              const SizedBox(height: 10),
              _copyRow(context.tr('room_id'), (m['room_id'] ?? '').toString()),
              _copyRow(context.tr('room_password'), (m['room_password'] ?? '').toString()),
            ])
          : Row(children: [
              const Icon(Icons.lock_rounded, color: AppColors.textDim),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  !joined ? context.tr('room_join_first') : (release != null ? '${context.tr('room_at')} ${fmtDateTime(release)}' : context.tr('room_soon')),
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ]),
    );
  }

  Widget _copyRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.textDim, fontSize: 13))),
          Text(value.isEmpty ? '-' : value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1)),
          IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.copy_rounded, size: 18), onPressed: value.isEmpty ? null : () => copyText(context, value)),
        ]),
      );
}
