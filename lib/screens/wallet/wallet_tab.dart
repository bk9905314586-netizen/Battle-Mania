import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import 'deposit_screen.dart';
import 'transactions_screen.dart';
import 'withdraw_screen.dart';
import 'withdrawal_history_screen.dart';

class WalletTab extends StatefulWidget {
  const WalletTab({super.key});
  @override
  State<WalletTab> createState() => _WalletTabState();
}

class _WalletTabState extends State<WalletTab> {
  int _reload = 0;

  Future<Map<String, dynamic>> _load() async {
    final s = await Api.get('wallet/summary.php');
    final t = await Api.get('wallet/transactions.php', q: {'limit': 5});
    if (mounted) context.read<AuthProvider>().refreshUser().catchError((_) {});
    return {'summary': s, 'tx': asList(t['items'])};
  }

  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(slideRoute(page));
    if (mounted) setState(() => _reload++);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          setState(() => _reload++);
          await Future.delayed(const Duration(milliseconds: 600));
        },
        child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(bottom: 120), children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 14), child: Text(context.tr('nav_wallet'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))),
          AsyncBody<Map<String, dynamic>>(
            key: ValueKey(_reload),
            skeleton: const SkeletonList(count: 2, height: 170),
            load: _load,
            builder: (c, d) {
              final s = asMap(d['summary']);
              final tx = d['tx'] as List<Map<String, dynamic>>;
              return Column(children: [
                FadeSlide(child: _balanceCard(c, s)),
                FadeSlide(
                  index: 1,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Row(children: [
                      Expanded(child: GradientButton(label: c.tr('deposit'), icon: Icons.add_circle_rounded, onPressed: () => _go(const DepositScreen()))),
                      const SizedBox(width: 12),
                      Expanded(child: GradientButton(label: c.tr('withdraw'), icon: Icons.arrow_circle_up_rounded, gradient: AppColors.goldGrad, onPressed: () => _go(const WithdrawScreen()))),
                    ]),
                  ),
                ),
                FadeSlide(
                  index: 2,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Row(children: [
                      _stat(c.tr('total_deposited'), s['total_deposited'], Icons.south_west_rounded, AppColors.blue),
                      const SizedBox(width: 10),
                      _stat(c.tr('total_withdrawn'), s['total_withdrawn'], Icons.north_east_rounded, AppColors.orange),
                      const SizedBox(width: 10),
                      _stat(c.tr('total_winning'), s['total_winnings'], Icons.emoji_events_rounded, AppColors.green),
                    ]),
                  ),
                ),
                FadeSlide(
                  index: 3,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Row(children: [
                      Expanded(child: SoftButton(label: c.tr('transactions'), icon: Icons.receipt_long_rounded, onPressed: () => _go(const TransactionsScreen()))),
                      const SizedBox(width: 12),
                      Expanded(child: SoftButton(label: c.tr('withdrawal_history'), icon: Icons.history_rounded, onPressed: () => _go(const WithdrawalHistoryScreen()))),
                    ]),
                  ),
                ),
                SectionTitle(c.tr('recent_transactions'), trailing: TextButton(onPressed: () => _go(const TransactionsScreen()), child: Text(c.tr('view_all')))),
                if (tx.isEmpty) EmptyState(text: c.tr('no_transactions'), icon: Icons.receipt_long_outlined),
                for (int i = 0; i < tx.length; i++) FadeSlide(index: i, child: TransactionTile(t: tx[i])),
              ]);
            },
          ),
        ]),
      ),
    );
  }

  Widget _balanceCard(BuildContext c, Map<String, dynamic> s) {
    Widget part(String label, dynamic v, IconData icon) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Icon(icon, size: 15, color: Colors.white70), const SizedBox(width: 5), Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600)))]),
              const SizedBox(height: 6),
              Row(children: [const CoinIcon(size: 20), const SizedBox(width: 6), Flexible(child: Text(fmtCoins(v), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)))]),
            ]),
          ),
        );
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(32), gradient: AppColors.darkGrad, boxShadow: [BoxShadow(color: AppColors.blue.withOpacity(0.45), blurRadius: 30, offset: const Offset(0, 14))]),
      child: Stack(children: [
        Positioned(right: -40, top: -50, child: Container(width: 150, height: 150, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.08)))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.tr('total_coins'), style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(children: [
            const CoinIcon(size: 46),
            const SizedBox(width: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: toD(s['balance'])),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Text(fmtCoins(v), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Colors.white)),
            ),
          ]),
          const SizedBox(height: 18),
          Row(children: [part(c.tr('deposit_coins'), s['deposit_balance'], Icons.sports_esports_rounded), const SizedBox(width: 10), part(c.tr('winning_coins_w'), s['winning_balance'], Icons.emoji_events_rounded)]),
          const SizedBox(height: 10),
          Text(c.tr('coins_rule'), style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.4)),
        ]),
      ]),
    );
  }

  Widget _stat(String label, dynamic v, IconData icon, Color color) => Expanded(
        child: AppCard(
          padding: const EdgeInsets.all(13),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: color.withOpacity(0.14), shape: BoxShape.circle), child: Icon(icon, size: 16, color: color)),
            const SizedBox(height: 8),
            Text(fmtCoins(v), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.dim, fontSize: 10.5)),
          ]),
        ),
      );
}
