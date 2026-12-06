import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class DepositScreen extends StatefulWidget {
  const DepositScreen({super.key});
  @override
  State<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends State<DepositScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _utr = TextEditingController();
  int _hist = 0;
  int? _method;
  Map<String, String> _server = {};

  @override
  void dispose() {
    _amount.dispose();
    _utr.dispose();
    super.dispose();
  }

  Future<void> _submit(Map<String, dynamic> info) async {
    setState(() => _server = {});
    if (!_form.currentState!.validate()) return;
    if (_method == null) {
      toast(context, L.t('choose_method'), error: true);
      return;
    }
    try {
      await withLoader(context, () => Api.post('deposits/create.php', {'amount': _amount.text.trim(), 'payment_method_id': _method, 'utr_number': _utr.text.trim()}));
      if (!mounted) return;
      _amount.clear();
      _utr.clear();
      setState(() => _hist++);
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          icon: const Icon(Icons.hourglass_top_rounded, color: AppColors.orange, size: 40),
          title: Text(L.t('deposit_submitted')),
          content: Text(L.t('deposit_pending_msg'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(L.t('ok')))],
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.errors.isNotEmpty) {
        setState(() => _server = e.errors);
        _form.currentState!.validate();
      }
      toast(context, e.errors.isEmpty ? e.text : L.t('fix_errors'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('deposit'))),
      body: AsyncBody<Map<String, dynamic>>(
        load: () => Api.get('deposits/info.php'),
        builder: (c, info) {
          final methods = asList(info['methods']);
          final min = toD(info['min_deposit']);
          final max = toD(info['max_deposit']);
          final rate = toD(info['coins_per_rupee']);
          if (_method == null && methods.isNotEmpty) _method = toI(methods.first['id']);
          final sel = methods.where((m) => toI(m['id']) == _method).toList();
          final m = sel.isEmpty ? null : sel.first;
          return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
            if (methods.isEmpty) EmptyState(text: c.tr('no_pay_methods'), icon: Icons.payments_outlined),
            if (methods.isNotEmpty) ...[
              Text(c.tr('payment_method'), style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final x in methods)
                  ChoiceChip(
                    label: Text((x['name'] ?? '').toString()),
                    selected: _method == toI(x['id']),
                    selectedColor: AppColors.purple,
                    backgroundColor: Colors.white10,
                    labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    onSelected: (_) => setState(() => _method = toI(x['id'])),
                  ),
              ]),
              if (m != null)
                GlassCard(
                  margin: const EdgeInsets.only(top: 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if ((m['upi_id'] ?? '').toString().isNotEmpty)
                      Row(children: [
                        Expanded(child: Text('UPI ID: ${m['upi_id']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                        IconButton(icon: const Icon(Icons.copy_rounded, size: 20), onPressed: () => copyText(context, m['upi_id'].toString())),
                      ]),
                    if (m['qr_url'] != null) Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: Img(m['qr_url'].toString(), width: 190, height: 190, radius: 6, placeholder: Icons.qr_code_2_rounded)))),
                    if ((m['instructions'] ?? '').toString().isNotEmpty) Text(m['instructions'].toString(), style: const TextStyle(color: Colors.white70, height: 1.5)),
                  ]),
                ),
              const SizedBox(height: 18),
              Form(
                key: _form,
                child: Column(children: [
                  AppField(
                    controller: _amount, label: '${c.tr('amount')} (₹)', icon: Icons.currency_rupee_rounded, keyboard: const TextInputType.numberWithOptions(decimal: true),
                    hint: '${fmtCoins(min)} - ${fmtCoins(max)}',
                    formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    validator: (v) {
                      final a = double.tryParse(v ?? '');
                      if (a == null) return c.tr('required');
                      if (a < min || a > max) return '${c.tr('amount_between')} ${fmtCoins(min)} - ${fmtCoins(max)}';
                      return _server['amount'];
                    },
                  ),
                  if (rate > 0) Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('1 ₹ = ${fmtCoins(rate)} ${c.tr('coins')}', style: const TextStyle(color: AppColors.gold, fontSize: 12)))),
                  AppField(
                    controller: _utr, label: c.tr('utr'), icon: Icons.tag_rounded, maxLength: 30, capitalization: TextCapitalization.characters,
                    formatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]'))],
                    validator: (v) {
                      if (v == null || v.trim().length < 10) return c.tr('invalid_utr');
                      return _server['utr_number'];
                    },
                  ),
                  Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(c.tr('utr_help'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)))),
                  GradientButton(label: c.tr('submit_deposit'), icon: Icons.check_circle_rounded, onPressed: () => _submit(info)),
                ]),
              ),
            ],
            SectionTitle(c.tr('deposit_history')),
            AsyncBody<List<Map<String, dynamic>>>(
              key: ValueKey(_hist),
              compact: true,
              load: () async => asList((await Api.get('deposits/history.php', q: {'limit': 20}))['items']),
              builder: (c2, items) {
                if (items.isEmpty) return EmptyState(text: c2.tr('no_deposits'), icon: Icons.account_balance_wallet_outlined);
                return Column(children: [
                  for (final d in items)
                    GlassCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('₹${fmtCoins(d['amount'])}  →  ${fmtCoins(d['coins'])} ${c2.tr('coins')}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text('UTR: ${d['utr_number']}', style: const TextStyle(fontSize: 11.5, color: AppColors.textDim)),
                            Text(fmtDateTime(d['created_at']), style: const TextStyle(fontSize: 11.5, color: AppColors.textDim)),
                            if ((d['note'] ?? '').toString().isNotEmpty) Text('${c2.tr('note')}: ${d['note']}', style: const TextStyle(fontSize: 11.5, color: AppColors.orange)),
                          ]),
                        ),
                        StatusChip((d['status'] ?? '').toString()),
                      ]),
                    ),
                ]);
              },
            ),
          ]);
        },
      ),
    );
  }
}
