import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class WithdrawalHistoryScreen extends StatefulWidget {
  const WithdrawalHistoryScreen({super.key});
  @override
  State<WithdrawalHistoryScreen> createState() => _WithdrawalHistoryScreenState();
}

class _WithdrawalHistoryScreenState extends State<WithdrawalHistoryScreen> {
  int _reload = 0;

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return AppScaffold(
      title: context.tr('withdrawal_history'),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() => _reload++);
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(top: 8, bottom: 30), children: [
          AsyncBody<List<Map<String, dynamic>>>(
            key: ValueKey(_reload),
            load: () async => asList((await Api.get('withdrawals/history.php', q: {'limit': 50}))['items']),
            builder: (c, items) {
              if (items.isEmpty) return EmptyState(text: c.tr('no_withdrawals'), icon: Icons.history_rounded);
              return Column(children: [for (int i = 0; i < items.length; i++) FadeSlide(index: i, child: _WithdrawCard(w: items[i]))]);
            },
          ),
        ]),
      ),
    );
  }
}

class _WithdrawCard extends StatelessWidget {
  final Map<String, dynamic> w;
  const _WithdrawCard({required this.w});

  @override
  Widget build(BuildContext context) {
    final method = (w['method'] ?? '').toString();
    final status = (w['status'] ?? '').toString();
    final code = w['redeem_code']?.toString();
    final icon = method == 'bank' ? Icons.account_balance_rounded : method == 'upi' ? Icons.qr_code_scanner_rounded : Icons.card_giftcard_rounded;
    return AppCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 46, height: 46, decoration: BoxDecoration(color: AppColors.blue.withOpacity(0.12), borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: AppColors.blue)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.tr('wm_$method'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)), Text(fmtDateTime(w['created_at']), style: const TextStyle(color: AppColors.dim, fontSize: 11.5))])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [CoinText(w['amount'], size: 16), const SizedBox(height: 3), StatusChip(status)]),
        ]),
        const SizedBox(height: 10),
        const Divider(height: 1, color: AppColors.line),
        if (toD(w['charge']) > 0) InfoRow(context.tr('charges'), fmtCoins(w['charge'])),
        InfoRow(context.tr('you_will_receive'), fmtCoins(w['net_amount'])),
        InfoRow(context.tr('request_id'), (w['request_id'] ?? '').toString(), trailing: Pressable(onTap: () => copyText(context, w['request_id'].toString()), child: const Icon(Icons.copy_rounded, size: 16, color: AppColors.blue))),
        if (method == 'bank') ...[
          InfoRow(context.tr('acc_holder'), (w['account_holder'] ?? '').toString()),
          InfoRow(context.tr('acc_number'), (w['account_number'] ?? '').toString()),
          InfoRow(context.tr('ifsc'), (w['ifsc_code'] ?? '').toString()),
        ],
        if (method == 'upi') InfoRow(context.tr('upi_id'), (w['upi_id'] ?? '').toString()),
        if (w['processed_at'] != null) InfoRow(context.tr('processed_at'), fmtDateTime(w['processed_at'])),
        if (method != 'google_play' && (w['payout_reference'] ?? '').toString().isNotEmpty) InfoRow(context.tr('payout_ref'), w['payout_reference'].toString()),
        if ((w['note'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${context.tr('note')}: ${w['note']}', style: const TextStyle(color: AppColors.orange, fontSize: 12.5, fontWeight: FontWeight.w700))),
        if (status == 'rejected') Padding(padding: const EdgeInsets.only(top: 6), child: Text(context.tr('refunded_msg'), style: const TextStyle(color: AppColors.blue, fontSize: 12.5, fontWeight: FontWeight.w700))),
        if (method == 'google_play') ...[
          const SizedBox(height: 12),
          if (code != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.green.withOpacity(0.14), AppColors.blue.withOpacity(0.08)]), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.green.withOpacity(0.4), width: 1.4)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [const Icon(Icons.card_giftcard_rounded, size: 18, color: AppColors.green), const SizedBox(width: 6), Text(context.tr('redeem_code'), style: const TextStyle(color: AppColors.dim, fontSize: 12.5, fontWeight: FontWeight.w700))]),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
                  child: Row(children: [
                    Expanded(child: SelectableText(code, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1.6))),
                    const SizedBox(width: 8),
                    SoftButton(label: context.tr('copy_code'), icon: Icons.copy_rounded, height: 40, onPressed: () => copyText(context, code)),
                  ]),
                ),
                if ((w['redeem_instructions'] ?? '').toString().isNotEmpty) ...[const SizedBox(height: 10), Text(w['redeem_instructions'].toString(), style: const TextStyle(color: AppColors.dim, fontSize: 12.5, height: 1.45))],
              ]),
            )
          else if (status != 'rejected')
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
              child: Row(children: [const Icon(Icons.hourglass_top_rounded, size: 18, color: AppColors.orange), const SizedBox(width: 8), Expanded(child: Text(context.tr('code_waiting'), style: const TextStyle(fontSize: 12.5, color: AppColors.dim)))]),
            ),
        ],
      ]),
    );
  }
}
