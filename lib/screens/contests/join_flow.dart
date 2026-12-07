import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../wallet/deposit_screen.dart';

/// Asks for the in-game name EVERY time, charges the entry fee from deposit coins, and shows nice popups.
/// Returns true when the player joined.
Future<bool> joinMatchFlow(BuildContext context, Map<String, dynamic> m) async {
  final auth = context.read<AuthProvider>();
  final ign = TextEditingController();
  final fee = toD(m['entry_fee']);
  final matchId = toI(m['id']);

  Widget row(String l, Widget v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [Expanded(child: Text(l, style: const TextStyle(color: AppColors.dim, fontSize: 13))), v]),
      );

  final ok = await showPopup(
    context,
    title: L.t('join_match'),
    message: (m['name'] ?? '').toString(),
    icon: Icons.sports_esports_rounded,
    primary: fee > 0 ? '${L.t('pay')} ${fmtCoins(fee)}' : L.t('join'),
    secondary: L.t('cancel'),
    content: Column(children: [
      row(L.t('entry_fee'), CoinText(fee, size: 14)),
      row(L.t('your_deposit_coins'), CoinText(auth.depositCoins, size: 14, color: auth.depositCoins >= fee ? AppColors.ink : AppColors.red)),
      const SizedBox(height: 10),
      AppField(controller: ign, label: L.t('ingame_name'), icon: Icons.person_pin_rounded, maxLength: 50),
    ]),
  );
  final name = ign.text.trim();
  if (ok != true || !context.mounted) return false;
  if (name.isEmpty) {
    toast(context, L.t('enter_ingame_name'), error: true);
    return false;
  }
  try {
    await withLoader(context, () => Api.post('matches/join.php', {'match_id': matchId, 'in_game_name': name}));
    try {
      await auth.refreshUser();
    } catch (_) {}
    if (!context.mounted) return true;
    await showPopup(context, title: L.t('joined_success'), message: L.t('joined_success_sub'), icon: Icons.check_rounded, color: AppColors.green);
    return true;
  } on ApiException catch (e) {
    if (!context.mounted) return false;
    if (e.code == 'insufficient_balance') {
      final add = await showPopup(context, title: L.t('not_enough_coins'), message: L.t('add_coins_msg'), icon: Icons.account_balance_wallet_rounded, color: AppColors.orange, primary: L.t('add_coins'), secondary: L.t('cancel'));
      if (add == true && context.mounted) Navigator.of(context).push(slideRoute(const DepositScreen()));
    } else {
      showPopup(context, title: L.t('cannot_join'), message: e.text, icon: Icons.error_rounded, color: AppColors.red);
    }
    return false;
  }
}
