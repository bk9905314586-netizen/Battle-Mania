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
  int _reload = 0;

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 14), child: Row(children: [Text(context.tr('nav_leaderboard'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))])),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: AppColors.shadowSm),
          child: Row(children: [
            for (final p in _periods)
              Expanded(
                child: Pressable(
                  onTap: () => setState(() => _period = p),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(gradient: _period == p ? AppColors.grad : null, borderRadius: BorderRadius.circular(18)),
                    child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(context.tr('p_$p'), style: TextStyle(fontSize: 12.5, fontWeight: _period == p ? FontWeight.w900 : FontWeight.w600, color: _period == p ? Colors.white : AppColors.dim)))),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: AsyncBody<Map<String, dynamic>>(
            key: ValueKey('$_period$_reload'),
            load: () => Api.get('leaderboard/list.php', q: {'period': _period, 'sort': 'coins'}),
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
                      for (int i = 0; i < rest.length; i++) FadeSlide(index: i, child: _row(c, rest[i])),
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

  Widget _podium(BuildContext c, List<Map<String, dynamic>> top) {
    Widget slot(int idx, double h, Color color) {
      if (idx >= top.length) return const Expanded(child: SizedBox());
      final r = top[idx];
      final name = (r['username'] ?? '').toString();
      return Expanded(
        child: FadeSlide(
          index: idx,
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (idx == 0) const Icon(Icons.workspace_premium_rounded, color: AppColors.gold, size: 34),
            Avatar(url: r['avatar_url']?.toString(), name: name, radius: idx == 0 ? 36 : 28, ring: color),
            const SizedBox(height: 6),
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: r['is_me'] == true ? AppColors.blue : AppColors.ink)),
            const SizedBox(height: 2),
            CoinText(r['winning_coins'], size: 13),
            Text('${r['matches_played']} ${c.tr('matches')} • ${r['matches_won']} ${c.tr('wins')}', style: const TextStyle(fontSize: 10, color: AppColors.dim), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Container(
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(borderRadius: const BorderRadius.vertical(top: Radius.circular(20)), gradient: LinearGradient(colors: [color, color.withOpacity(0.35)], begin: Alignment.topCenter, end: Alignment.bottomCenter), boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 6))]),
              child: Text('${idx + 1}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
            ),
          ]),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        slot(1, 80, const Color(0xFF9FB3CC)),
        slot(0, 112, AppColors.gold),
        slot(2, 64, const Color(0xFFD28B4F)),
      ]),
    );
  }

  Widget _row(BuildContext c, Map<String, dynamic> r) {
    final me = r['is_me'] == true;
    final name = (r['username'] ?? '').toString();
    return AppCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      gradient: me ? LinearGradient(colors: [AppColors.blue.withOpacity(0.16), AppColors.sky.withOpacity(0.08)]) : null,
      child: Row(children: [
        SizedBox(width: 36, child: Text('#${r['rank']}', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.dim))),
        Avatar(url: r['avatar_url']?.toString(), name: name, radius: 19),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('${r['matches_played']} ${c.tr('matches')} • ${r['matches_won']} ${c.tr('wins')}', style: const TextStyle(fontSize: 11.5, color: AppColors.dim)),
          ]),
        ),
        CoinText(r['winning_coins'], size: 15),
      ]),
    );
  }

  Widget _meBar(BuildContext c, Map<String, dynamic>? me) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(gradient: AppColors.darkGrad, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: AppColors.blue.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))]),
      child: me == null
          ? Text(c.tr('not_ranked'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))
          : Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)), child: Text('#${me['rank']}', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.deep))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(c.tr('your_rank'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)), Text('${me['matches_played']} ${c.tr('matches')} • ${me['matches_won']} ${c.tr('wins')}', style: const TextStyle(color: Colors.white70, fontSize: 11.5))])),
              CoinText(me['winning_coins'], size: 15, color: Colors.white),
            ]),
    );
  }
}
