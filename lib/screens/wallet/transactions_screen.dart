import 'package:flutter/material.dart';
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
    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('transactions'))),
      body: Column(children: [
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            for (final f in _filters)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(context.tr('f_$f')),
                  selected: _filter == f,
                  selectedColor: AppColors.purple,
                  backgroundColor: Colors.white10,
                  labelStyle: TextStyle(color: Colors.white, fontWeight: _filter == f ? FontWeight.w800 : FontWeight.w500),
                  onSelected: (_) {
                    setState(() => _filter = f);
                    _load(reset: true);
                  },
                ),
              ),
          ]),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _load(reset: true),
            child: ListView(controller: _sc, physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(top: 10, bottom: 30), children: [
              if (_items.isEmpty && !_loading && _error == null) EmptyState(text: context.tr('no_transactions'), icon: Icons.receipt_long_outlined),
              for (final t in _items) TransactionTile(t: t, detailed: true),
              if (_loading) const Padding(padding: EdgeInsets.all(20), child: Center(child: RotatingLogo(size: 34))),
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

  @override
  Widget build(BuildContext context) {
    final credit = t['direction'] == 'credit';
    final type = (t['type'] ?? '').toString();
    final color = credit ? AppColors.green : AppColors.red;
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle),
            child: Icon(credit ? Icons.south_west_rounded : Icons.north_east_rounded, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('tx_$type'), style: const TextStyle(fontWeight: FontWeight.w800)),
              Text('${fmtDate(t['created_at'])}  •  ${fmtTime(t['created_at'])}', style: const TextStyle(color: AppColors.textDim, fontSize: 11.5)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${credit ? '+' : '-'}${fmtCoins(t['amount'])}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color)),
            StatusChip((t['status'] ?? 'success').toString()),
          ]),
        ]),
        if (detailed) ...[
          const SizedBox(height: 10),
          if ((t['description'] ?? '').toString().isNotEmpty) Text(t['description'].toString(), style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text('${context.tr('prev_balance')}: ${fmtCoins(t['balance_before'])}', style: const TextStyle(fontSize: 11.5, color: AppColors.textDim))),
            Expanded(child: Text('${context.tr('new_balance')}: ${fmtCoins(t['balance_after'])}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 11.5, color: AppColors.textDim))),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: Text('${context.tr('txn_id')}: ${t['txn_id']}', style: const TextStyle(fontSize: 11, color: AppColors.textDim))),
            InkWell(onTap: () => copyText(context, t['txn_id'].toString()), child: const Icon(Icons.copy_rounded, size: 15, color: AppColors.textDim)),
          ]),
        ],
      ]),
    );
  }
}
