import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class LeaderboardTab extends StatefulWidget {
  const LeaderboardTab({super.key});
  @override
  State<LeaderboardTab> createState() => _LeaderboardTabState();
}

class _LeaderboardTabState extends State<LeaderboardTab> {
  static const _periods = ['daily', 'weekly', 'monthly', 'all_time'];
  String _period = 'daily';
  String _sort = 'coins';
  int _reload = 0;

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(children: [
            Expanded(child: Text(context.tr('nav_leaderboard'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
            _sortBtn('coins', Icons.monetization_on_rounded),
            const SizedBox(width: 6),
            _sortBtn('kills', Icons.gps_fixed_rounded),
          ]),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            for (final p in _periods)
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _period = p),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(gradient: _period == p ? AppColors.grad : null, borderRadius: BorderRadius.circular(11)),
                    child: Center(child: Text(context.tr('p_$p'), style: TextStyle(fontSize: 12, fontWeight: _period == p ? FontWeight.w800 : FontWeight.w500, color: _period == p ? Colors.white : AppColors.textDim))),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: AsyncBody<Map<String, dynamic>>(
            key: ValueKey('$_period$_sort$_reload'),
            load: () => Api.get('leaderboard/list.php', q: {'period': _period, 'sort': _sort}),
            builder: (c, d) {
              final items = asList(d['items']);
              final me = d['me'] == null ? null : asMap(d['me']);
              if (items.isEmpty) return EmptyState(text: c.tr('no_rankings'), icon: Icons.leaderboard_outlined);
              final top = items.take(3).toList();
              final rest = items.skip(3).toList();
              return Column(children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      setState(() => _reload++);
                      await Future.delayed(const Duration(milliseconds: 500));
                    },
                    child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(bottom: 12), children: [
                      _podium(c, top),
                      for (final r in rest) _row(c, r),
                    ]),
                  ),
                ),
                _meBar(c, me),
              ]);
            },
          ),
        ),
      ]),
    );
  }

  Widget _sortBtn(String s, IconData icon) => GestureDetector(
        onTap: () => setState(() => _sort = s),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(gradient: _sort == s ? AppColors.grad : null, color: _sort == s ? null : Colors.white10, shape: BoxShape.circle),
          child: Icon(icon, size: 18),
        ),
      );

  String _primary(Map<String, dynamic> r) => _sort == 'kills' ? '${r['total_kills']}' : fmtCoins(r['winning_coins']);

  Widget _podium(BuildContext c, List<Map<String, dynamic>> top) {
    Widget slot(int idx, double h, Color color) {
      if (idx >= top.length) return const Expanded(child: SizedBox());
      final r = top[idx];
      final name = (r['username'] ?? '').toString();
      return Expanded(
        child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (idx == 0) const Icon(Icons.workspace_premium_rounded, color: AppColors.gold, size: 30),
          Avatar(url: r['avatar_url']?.toString(), name: name, radius: idx == 0 ? 34 : 27, ring: color),
          const SizedBox(height: 6),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: r['is_me'] == true ? AppColors.gold : Colors.white)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(_sort == 'kills' ? Icons.gps_fixed_rounded : Icons.monetization_on_rounded, size: 13, color: _sort == 'kills' ? AppColors.red : AppColors.gold),
            const SizedBox(width: 3),
            Text(_primary(r), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          ]),
          Text(_sort == 'kills' ? '${fmtCoins(r['winning_coins'])} ${c.tr('coins')}' : '${r['total_kills']} ${c.tr('kills')}', style: const TextStyle(fontSize: 10.5, color: AppColors.textDim)),
          const SizedBox(height: 6),
          Container(
            height: h,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              gradient: LinearGradient(colors: [color.withOpacity(0.55), color.withOpacity(0.08)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
            ),
            child: Text('${idx + 1}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          ),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        slot(1, 78, const Color(0xFFC0C7D6)),
        slot(0, 108, AppColors.gold),
        slot(2, 62, const Color(0xFFCD7F32)),
      ]),
    );
  }

  Widget _row(BuildContext c, Map<String, dynamic> r) {
    final me = r['is_me'] == true;
    final name = (r['username'] ?? '').toString();
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      gradient: me ? LinearGradient(colors: [AppColors.purple.withOpacity(0.3), AppColors.blue.withOpacity(0.15)]) : null,
      child: Row(children: [
        SizedBox(width: 34, child: Text('#${r['rank']}', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.textDim))),
        Avatar(url: r['avatar_url']?.toString(), name: name, radius: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          CoinText(r['winning_coins'], size: 13),
          Text('${r['total_kills']} ${c.tr('kills')}', style: const TextStyle(fontSize: 11, color: AppColors.textDim)),
        ]),
      ]),
    );
  }

  Widget _meBar(BuildContext c, Map<String, dynamic>? me) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(color: const Color(0xFF14142A), border: Border(top: BorderSide(color: AppColors.purple.withOpacity(0.5)))),
      child: me == null
          ? Text(c.tr('not_ranked'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim))
          : Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(gradient: AppColors.grad, borderRadius: BorderRadius.circular(99)), child: Text('#${me['rank']}', style: const TextStyle(fontWeight: FontWeight.w900))),
              const SizedBox(width: 12),
              Expanded(child: Text(c.tr('your_rank'), style: const TextStyle(fontWeight: FontWeight.w700))),
              CoinText(me['winning_coins'], size: 13),
              const SizedBox(width: 12),
              Text('${me['total_kills']} ${c.tr('kills')}', style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
            ]),
    );
  }
}
