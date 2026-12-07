import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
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
  bool _busy = false;
  Map<String, String> _server = {};

  @override
  void dispose() {
    _amount.dispose();
    _utr.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _server = {});
    if (!_form.currentState!.validate()) return;
    if (_method == null) {
      toast(context, L.t('choose_method'), error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await Api.post('deposits/create.php', {'amount': _amount.text.trim(), 'payment_method_id': _method, 'utr_number': _utr.text.trim()});
      if (!mounted) return;
      _amount.clear();
      _utr.clear();
      setState(() {
        _busy = false;
        _hist++;
      });
      showPopup(context, title: L.t('deposit_submitted'), message: L.t('deposit_pending_msg'), icon: Icons.hourglass_top_rounded, color: AppColors.orange);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (e.errors.isNotEmpty) _server = e.errors;
      });
      if (e.errors.isNotEmpty) _form.currentState!.validate();
      showPopup(context, title: L.t('deposit_failed'), message: e.errors.isEmpty ? e.text : L.t('fix_errors'), icon: Icons.error_rounded, color: AppColors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return AppScaffold(
      title: context.tr('deposit'),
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
          return ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 40), children: [
            if (methods.isEmpty) EmptyState(text: c.tr('no_pay_methods'), icon: Icons.payments_outlined),
            if (methods.isNotEmpty) ...[
              Text(c.tr('payment_method'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final x in methods)
                  Pressable(
                    onTap: () => setState(() => _method = toI(x['id'])),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                      decoration: BoxDecoration(gradient: _method == toI(x['id']) ? AppColors.grad : null, color: _method == toI(x['id']) ? null : Colors.white, borderRadius: BorderRadius.circular(99), boxShadow: AppColors.shadowSm),
                      child: Text((x['name'] ?? '').toString(), style: TextStyle(fontWeight: FontWeight.w800, color: _method == toI(x['id']) ? Colors.white : AppColors.ink)),
                    ),
                  ),
              ]),
              if (m != null)
                AppCard(
                  margin: const EdgeInsets.only(top: 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if ((m['upi_id'] ?? '').toString().isNotEmpty)
                      Row(children: [
                        const Icon(Icons.account_balance_wallet_rounded, color: AppColors.blue),
                        const SizedBox(width: 10),
                        Expanded(child: Text('UPI: ${m['upi_id']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
                        SoftButton(label: c.tr('copy_code'), icon: Icons.copy_rounded, height: 38, onPressed: () => copyText(context, m['upi_id'].toString())),
                      ]),
                    if (m['qr_url'] != null)
                      Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.line)), child: Img(m['qr_url'].toString(), width: 190, height: 190, radius: 12, placeholder: Icons.qr_code_2_rounded)))),
                    if ((m['instructions'] ?? '').toString().isNotEmpty) Text(m['instructions'].toString(), style: const TextStyle(color: AppColors.dim, height: 1.5)),
                  ]),
                ),
              const SizedBox(height: 20),
              Form(
                key: _form,
                child: Column(children: [
                  AppField(
                    controller: _amount, label: '${c.tr('amount')} (₹)', icon: Icons.currency_rupee_rounded, keyboard: const TextInputType.numberWithOptions(decimal: true),
                    hint: '${fmtCoins(min)} - ${fmtCoins(max)}', formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    validator: (v) {
                      final a = double.tryParse(v ?? '');
                      if (a == null) return c.tr('required');
                      if (a < min || a > max) return '${c.tr('amount_between')} ${fmtCoins(min)} - ${fmtCoins(max)}';
                      return _server['amount'];
                    },
                  ),
                  if (rate > 0) Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(mainAxisSize: MainAxisSize.min, children: [const CoinIcon(size: 18), const SizedBox(width: 6), Text('1 ₹ = ${fmtCoins(rate)} ${c.tr('coins')}', style: const TextStyle(color: AppColors.orange, fontSize: 12.5, fontWeight: FontWeight.w800))]))),
                  AppField(
                    controller: _utr, label: c.tr('utr'), icon: Icons.tag_rounded, maxLength: 30, capitalization: TextCapitalization.characters,
                    formatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]'))],
                    validator: (v) => (v == null || v.trim().length < 10) ? c.tr('invalid_utr') : _server['utr_number'],
                  ),
                  Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 16), child: Text(c.tr('utr_help'), style: const TextStyle(color: AppColors.dim, fontSize: 12.5)))),
                  GradientButton(label: c.tr('submit_deposit'), icon: Icons.check_circle_rounded, loading: _busy, onPressed: _submit),
                ]),
              ),
            ],
            SectionTitle(c.tr('deposit_history')),
            AsyncBody<List<Map<String, dynamic>>>(
              key: ValueKey(_hist),
              skeleton: const SkeletonList(count: 2, height: 80),
              load: () async => asList((await Api.get('deposits/history.php', q: {'limit': 20}))['items']),
              builder: (c2, items) {
                if (items.isEmpty) return EmptyState(text: c2.tr('no_deposits'), icon: Icons.account_balance_wallet_outlined);
                return Column(children: [
                  for (final d in items)
                    AppCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('₹${fmtCoins(d['amount'])}  →  ${fmtCoins(d['coins'])} ${c2.tr('coins')}', style: const TextStyle(fontWeight: FontWeight.w900)),
                            Text('UTR: ${d['utr_number']}', style: const TextStyle(fontSize: 11.5, color: AppColors.dim)),
                            Text(fmtDateTime(d['created_at']), style: const TextStyle(fontSize: 11.5, color: AppColors.dim)),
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
