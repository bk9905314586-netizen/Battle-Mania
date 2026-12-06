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
    if (mounted) context.read<AuthProvider>().setBalance(toD(s['balance']));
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
        child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(bottom: 24), children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4), child: Text(context.tr('nav_wallet'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
          AsyncBody<Map<String, dynamic>>(
            key: ValueKey(_reload),
            load: _load,
            builder: (c, d) {
              final s = asMap(d['summary']);
              final tx = d['tx'] as List<Map<String, dynamic>>;
              return Column(children: [
                _balanceCard(c, toD(s['balance'])),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Row(children: [
                    Expanded(child: GradientButton(label: c.tr('deposit'), icon: Icons.add_circle_rounded, onPressed: () => _go(const DepositScreen()))),
                    const SizedBox(width: 12),
                    Expanded(child: GradientButton(label: c.tr('withdraw'), icon: Icons.account_balance_rounded, gradient: AppColors.goldGrad, onPressed: () => _go(const WithdrawScreen()))),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Row(children: [
                    _stat(c.tr('total_deposited'), s['total_deposited'], Icons.south_west_rounded, AppColors.blue),
                    const SizedBox(width: 10),
                    _stat(c.tr('total_withdrawn'), s['total_withdrawn'], Icons.north_east_rounded, AppColors.orange),
                    const SizedBox(width: 10),
                    _stat(c.tr('total_winning'), s['total_winnings'], Icons.emoji_events_rounded, AppColors.green),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Row(children: [
                    Expanded(child: OutlineBtn(label: c.tr('transactions'), icon: Icons.receipt_long_rounded, onPressed: () => _go(const TransactionsScreen()))),
                    const SizedBox(width: 12),
                    Expanded(child: OutlineBtn(label: c.tr('withdrawal_history'), icon: Icons.history_rounded, onPressed: () => _go(const WithdrawalHistoryScreen()))),
                  ]),
                ),
                SectionTitle(c.tr('recent_transactions'), trailing: TextButton(onPressed: () => _go(const TransactionsScreen()), child: Text(c.tr('view_all')))),
                if (tx.isEmpty) EmptyState(text: c.tr('no_transactions'), icon: Icons.receipt_long_outlined),
                for (final t in tx) TransactionTile(t: t),
              ]);
            },
          ),
        ]),
      ),
    );
  }

  Widget _balanceCard(BuildContext c, double balance) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(colors: [Color(0xFF5B3DF5), Color(0xFF2F8CFF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: AppColors.purple.withOpacity(0.45), blurRadius: 30, offset: const Offset(0, 12))],
      ),
      child: Stack(children: [
        Positioned(right: -20, top: -20, child: Icon(Icons.monetization_on_rounded, size: 120, color: Colors.white.withOpacity(0.08))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.tr('available_coins'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.monetization_on_rounded, color: AppColors.gold, size: 34),
            const SizedBox(width: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: balance),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Text(fmtCoins(v), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
            ),
          ]),
        ]),
      ]),
    );
  }

  Widget _stat(String label, dynamic v, IconData icon, Color color) => Expanded(
        child: GlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 6),
            Text(fmtCoins(v), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textDim, fontSize: 10.5)),
          ]),
        ),
      );
}
