import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import 'withdrawal_history_screen.dart';

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});
  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _form = GlobalKey<FormState>();
  final _c = {for (final k in ['amount', 'account_holder', 'account_number', 'ifsc_code', 'bank_name', 'upi_id']) k: TextEditingController()};
  String? _method;
  bool _busy = false;
  Map<String, String> _server = {};

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _charge(Map<String, dynamic> info, double amount) {
    final v = toD(info['charge']);
    return info['charge_type'] == 'flat' ? v : amount * v / 100;
  }

  String? _req(String k, String? v, [bool Function(String)? ok, String? msgKey]) {
    if (v == null || v.trim().isEmpty) return L.t('required');
    if (ok != null && !ok(v.trim())) return L.t(msgKey ?? 'required');
    return _server[k];
  }

  Future<void> _submit() async {
    setState(() => _server = {});
    if (!_form.currentState!.validate()) return;
    final body = <String, dynamic>{'method': _method, 'amount': _c['amount']!.text.trim()};
    if (_method == 'bank') {
      for (final k in ['account_holder', 'account_number', 'ifsc_code', 'bank_name']) {
        body[k] = _c[k]!.text.trim();
      }
    } else if (_method == 'upi') {
      body['upi_id'] = _c['upi_id']!.text.trim();
    }
    final auth = context.read<AuthProvider>();
    setState(() => _busy = true);
    try {
      final d = await Api.post('withdrawals/create.php', body);
      try {
        await auth.refreshUser();
      } catch (_) {}
      if (!mounted) return;
      setState(() => _busy = false);
      await showPopup(context, title: L.t('withdraw_submitted'), message: '${L.t('request_id')}: ${d['request_id']}\n${L.t('you_will_receive')}: ${fmtCoins(d['net_amount'])}', icon: Icons.check_rounded, color: AppColors.green);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(slideRoute(const WithdrawalHistoryScreen()));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (e.errors.isNotEmpty) _server = e.errors;
      });
      if (e.errors.isNotEmpty) _form.currentState!.validate();
      showPopup(context, title: L.t('withdraw_failed'), message: e.errors.isEmpty ? e.text : L.t('fix_errors'), icon: Icons.error_rounded, color: AppColors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return AppScaffold(
      title: context.tr('withdraw'),
      body: AsyncBody<Map<String, dynamic>>(
        load: () => Api.get('withdrawals/info.php'),
        builder: (c, info) {
          final enabled = asMap(info['methods']);
          final avail = <String>[for (final k in ['bank', 'upi', 'google_play']) if (enabled[k] == true) k];
          if (_method == null && avail.isNotEmpty) _method = avail.first;
          final winning = toD(info['winning_balance']);
          final min = toD(info['min_withdrawal']);
          final max = toD(info['max_withdrawal']);
          final amt = double.tryParse(_c['amount']!.text) ?? 0;
          final charge = _charge(info, amt);
          final icons = {'bank': Icons.account_balance_rounded, 'upi': Icons.qr_code_scanner_rounded, 'google_play': Icons.card_giftcard_rounded};
          return ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 40), children: [
            AppCard(
              gradient: AppColors.goldGrad,
              shadow: [BoxShadow(color: AppColors.gold.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 10))],
              child: Row(children: [
                const CoinIcon(size: 46),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(c.tr('winning_coins_w'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)), Text(fmtCoins(winning), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white))])),
              ]),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(4, 10, 4, 0), child: Text(c.tr('only_winning_rule'), style: const TextStyle(color: AppColors.dim, fontSize: 12.5, height: 1.4))),
            if (avail.isEmpty) EmptyState(text: c.tr('no_withdraw_methods'), icon: Icons.block_rounded),
            if (avail.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(c.tr('withdraw_method'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              const SizedBox(height: 10),
              Row(children: [
                for (final k in avail)
                  Expanded(
                    child: Pressable(
                      onTap: () => setState(() => _method = k),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(gradient: _method == k ? AppColors.grad : null, color: _method == k ? null : Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: _method == k ? [BoxShadow(color: AppColors.blue.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 8))] : AppColors.shadowSm),
                        child: Column(children: [
                          Icon(icons[k], size: 26, color: _method == k ? Colors.white : AppColors.blue),
                          const SizedBox(height: 7),
                          Text(c.tr('wm_$k'), textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _method == k ? Colors.white : AppColors.ink)),
                        ]),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 20),
              Form(
                key: _form,
                child: Column(children: [
                  AppField(
                    controller: _c['amount']!, label: c.tr('amount'), icon: Icons.monetization_on_rounded, keyboard: const TextInputType.numberWithOptions(decimal: true),
                    hint: '${fmtCoins(min)} - ${fmtCoins(max)}', formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    validator: (v) {
                      final a = double.tryParse(v ?? '');
                      if (a == null) return c.tr('required');
                      if (a < min || a > max) return '${c.tr('amount_between')} ${fmtCoins(min)} - ${fmtCoins(max)}';
                      if (a > winning) return c.tr('err_insufficient_winning');
                      return _server['amount'];
                    },
                  ),
                  if (_method == 'bank') ...[
                    AppField(controller: _c['account_holder']!, label: c.tr('acc_holder'), icon: Icons.person_rounded, capitalization: TextCapitalization.words, validator: (v) => _req('account_holder', v, (s) => s.length >= 2)),
                    AppField(controller: _c['account_number']!, label: c.tr('acc_number'), icon: Icons.numbers_rounded, keyboard: TextInputType.number, maxLength: 18, formatters: [FilteringTextInputFormatter.digitsOnly], validator: (v) => _req('account_number', v, (s) => RegExp(r'^[0-9]{9,18}$').hasMatch(s), 'invalid_account')),
                    AppField(controller: _c['ifsc_code']!, label: c.tr('ifsc'), icon: Icons.code_rounded, maxLength: 11, capitalization: TextCapitalization.characters, validator: (v) => _req('ifsc_code', v?.toUpperCase(), (s) => RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(s), 'invalid_ifsc')),
                    AppField(controller: _c['bank_name']!, label: c.tr('bank_name'), icon: Icons.account_balance_rounded, capitalization: TextCapitalization.words, validator: (v) => _req('bank_name', v)),
                  ],
                  if (_method == 'upi') AppField(controller: _c['upi_id']!, label: c.tr('upi_id'), icon: Icons.alternate_email_rounded, keyboard: TextInputType.emailAddress, validator: (v) => _req('upi_id', v, (s) => RegExp(r'^[A-Za-z0-9.\-_]{2,60}@[A-Za-z]{2,30}$').hasMatch(s), 'invalid_upi')),
                  if (_method == 'google_play') AppCard(margin: const EdgeInsets.only(bottom: 14), child: Row(children: [const Icon(Icons.info_rounded, color: AppColors.blue), const SizedBox(width: 10), Expanded(child: Text(c.tr('gplay_info'), style: const TextStyle(color: AppColors.dim, fontSize: 13, height: 1.4)))])),
                  if (charge > 0) Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('${c.tr('charges')}: ${fmtCoins(charge)}  •  ${c.tr('you_will_receive')}: ${fmtCoins((amt - charge) < 0 ? 0 : (amt - charge))}', style: const TextStyle(color: AppColors.orange, fontSize: 12.5, fontWeight: FontWeight.w700)))),
                  GradientButton(label: c.tr('request_withdrawal'), icon: Icons.send_rounded, loading: _busy, onPressed: _submit),
                ]),
              ),
            ],
          ]);
        },
      ),
    );
  }
}
