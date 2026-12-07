import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/api.dart';
import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class ReferralScreen extends StatelessWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return AppScaffold(
      title: context.tr('refer_earn'),
      body: AsyncBody<Map<String, dynamic>>(
        load: () => Api.get('referral/info.php'),
        builder: (c, d) {
          final code = (d['code'] ?? '').toString();
          final items = asList(d['items']);
          final enabled = d['enabled'] == true;
          Widget step(int n, String t) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(children: [
                  Container(width: 30, height: 30, alignment: Alignment.center, decoration: const BoxDecoration(gradient: AppColors.grad, shape: BoxShape.circle), child: Text('$n', style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white))),
                  const SizedBox(width: 12),
                  Expanded(child: Text(t, style: const TextStyle(height: 1.35, fontWeight: FontWeight.w600))),
                ]),
              );
          return ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 40), children: [
            FadeSlide(
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(gradient: AppColors.goldGrad, borderRadius: BorderRadius.circular(32), boxShadow: [BoxShadow(color: AppColors.gold.withOpacity(0.45), blurRadius: 28, offset: const Offset(0, 12))]),
                child: Column(children: [
                  const Icon(Icons.card_giftcard_rounded, size: 46, color: Colors.white),
                  const SizedBox(height: 8),
                  Text(c.tr('your_referral_code'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(code, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 4, color: AppColors.ink)),
                      const SizedBox(width: 12),
                      Pressable(onTap: () => copyText(context, code), child: const Icon(Icons.copy_rounded, color: AppColors.blue)),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: GradientButton(
                      label: c.tr('share_code'),
                      icon: Icons.share_rounded,
                      gradient: const LinearGradient(colors: [Color(0xFF55AEFF), Color(0xFF1B6EF3)]),
                      onPressed: enabled ? () => Share.share('${c.tr('share_text')} $code\n${AppConfig.appName}') : null,
                    ),
                  ),
                ]),
              ),
            ),
            if (!enabled) Padding(padding: const EdgeInsets.only(top: 12), child: Text(c.tr('referral_off'), style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700))),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: AppCard(child: Column(children: [const Icon(Icons.groups_rounded, color: AppColors.blue, size: 28), const SizedBox(height: 6), Text('${d['total_referrals']}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)), Text(c.tr('total_referrals'), style: const TextStyle(color: AppColors.dim, fontSize: 12))]))),
              const SizedBox(width: 12),
              Expanded(child: AppCard(child: Column(children: [const CoinIcon(size: 30), const SizedBox(height: 6), Text(fmtCoins(d['total_coins']), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)), Text(c.tr('referral_coins'), style: const TextStyle(color: AppColors.dim, fontSize: 12))]))),
            ]),
            SectionTitle(c.tr('how_it_works')),
            AppCard(child: Column(children: [step(1, c.tr('ref_step1')), step(2, '${c.tr('ref_step2')} ${fmtCoins(d['bonus_new'])} ${c.tr('coins')}'), step(3, '${c.tr('ref_step3')} ${fmtCoins(d['bonus_referrer'])} ${c.tr('coins')}')])),
            SectionTitle(c.tr('my_referrals')),
            if (items.isEmpty) EmptyState(text: c.tr('no_referrals'), icon: Icons.group_add_rounded),
            for (final r in items)
              AppCard(
                margin: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Avatar(name: (r['username'] ?? '').toString(), radius: 19),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('@${r['username']}', style: const TextStyle(fontWeight: FontWeight.w800)), Text(fmtDate(r['date']), style: const TextStyle(color: AppColors.dim, fontSize: 11.5))])),
                  CoinText(r['reward'], size: 14, color: AppColors.green),
                ]),
              ),
          ]);
        },
      ),
    );
  }
}
