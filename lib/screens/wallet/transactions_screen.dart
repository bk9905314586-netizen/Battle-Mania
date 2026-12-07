import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  static const _filters = ['all', 'deposit', 'withdrawal', 'winning', 'entry_fee', 'refund'];
  final ScrollController _sc = ScrollController();
  String _filter = 'all';
  final List<Map<String, dynamic>> _items = [];
  int _page = 1;
  bool _more = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sc.addListener(() {
      if (_sc.position.pixels > _sc.position.maxScrollExtent - 300) _load();
    });
    _load(reset: true);
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    if (reset) {
      _items.clear();
      _page = 1;
      _more = true;
    }
    if (!_more) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await Api.get('wallet/transactions.php', q: {'filter': _filter, 'page': _page, 'limit': 20});
      _items.addAll(asList(d['items']));
      _more = d['has_more'] == true;
      _page++;
    } on ApiException catch (e) {
      _error = e.text;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return AppScaffold(
      title: context.tr('transactions'),
      body: Column(children: [
        SizedBox(
          height: 46,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            for (final f in _filters)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Pressable(
                  onTap: () {
                    setState(() => _filter = f);
                    _load(reset: true);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(gradient: _filter == f ? AppColors.grad : null, color: _filter == f ? null : Colors.white, borderRadius: BorderRadius.circular(99), boxShadow: AppColors.shadowSm),
                    child: Text(context.tr('f_$f'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: _filter == f ? Colors.white : AppColors.dim)),
                  ),
                ),
              ),
          ]),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _load(reset: true),
            child: ListView(controller: _sc, physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(top: 12, bottom: 30), children: [
              if (_items.isEmpty && !_loading && _error == null) EmptyState(text: context.tr('no_transactions'), icon: Icons.receipt_long_outlined),
              for (final t in _items) TransactionTile(t: t, detailed: true),
              if (_loading) const Padding(padding: EdgeInsets.only(top: 6), child: SkeletonList(count: 2, height: 90)),
              if (_error != null) ErrorState(message: _error!, onRetry: () => _load()),
            ]),
          ),
        ),
      ]),
    );
  }
}

class TransactionTile extends StatelessWidget {
  final Map<String, dynamic> t;
  final bool detailed;
  const TransactionTile({super.key, required this.t, this.detailed = false});

  IconData _icon(String type) {
    switch (type) {
      case 'deposit':
        return Icons.add_card_rounded;
      case 'entry_fee':
        return Icons.sports_esports_rounded;
      case 'winning':
        return Icons.emoji_events_rounded;
      case 'kill_reward':
        return Icons.gps_fixed_rounded;
      case 'withdrawal':
        return Icons.arrow_circle_up_rounded;
      case 'refund':
        return Icons.replay_circle_filled_rounded;
      default:
        return Icons.stars_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final credit = t['direction'] == 'credit';
    final type = (t['type'] ?? '').toString();
    final color = credit ? AppColors.green : AppColors.red;
    return AppCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 46, height: 46, decoration: BoxDecoration(color: color.withOpacity(0.13), borderRadius: BorderRadius.circular(16)), child: Icon(_icon(type), size: 23, color: color)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('tx_$type'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
              Text('${fmtDate(t['created_at'])}  •  ${fmtTime(t['created_at'])}', style: const TextStyle(color: AppColors.dim, fontSize: 11.5)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${credit ? '+' : '-'}${fmtCoins(t['amount'])}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: color)),
            const SizedBox(height: 3),
            StatusChip((t['status'] ?? 'success').toString()),
          ]),
        ]),
        if (detailed) ...[
          const SizedBox(height: 10),
          if ((t['description'] ?? '').toString().isNotEmpty) Text(t['description'].toString(), style: const TextStyle(color: AppColors.dim, fontSize: 12.5, height: 1.4)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFF1F7FF), borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              Row(children: [
                Expanded(child: Text('${context.tr('prev_balance')}: ${fmtCoins(t['balance_before'])}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                Expanded(child: Text('${context.tr('new_balance')}: ${fmtCoins(t['balance_after'])}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: Text('${context.tr('txn_id')}: ${t['txn_id']}', style: const TextStyle(fontSize: 11, color: AppColors.dim))),
                Pressable(onTap: () => copyText(context, t['txn_id'].toString()), child: const Icon(Icons.copy_rounded, size: 16, color: AppColors.blue)),
              ]),
            ]),
          ),
        ],
      ]),
    );
  }
}
