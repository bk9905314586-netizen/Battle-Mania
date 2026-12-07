import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';
import '../contests/contest_widgets.dart';
import '../language_screen.dart';
import '../notifications/notifications_screen.dart';
import '../wallet/withdrawal_history_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'info_page_screen.dart';
import 'referral_screen.dart';
import 'stats_screen.dart';
import 'support_screen.dart';

class ProfileTab extends StatefulWidget {
  final void Function(int) onGoTab;
  const ProfileTab({super.key, required this.onGoTab});
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  @override
  void initState() {
    super.initState();
    context.read<AuthProvider>().refreshUser().catchError((_) {});
  }

  Future<void> _photo() async {
    final auth = context.read<AuthProvider>();
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
    if (x == null || !mounted) return;
    try {
      await withLoader(context, () async {
        await Api.upload('profile/upload_avatar.php', 'avatar', x.path);
        await auth.refreshUser();
      });
      if (mounted) toast(context, L.t('photo_updated'));
    } on ApiException catch (e) {
      if (mounted) showPopup(context, title: L.t('upload_failed'), message: e.text, icon: Icons.error_rounded, color: AppColors.red);
    }
  }

  Future<void> _logout() async {
    final ok = await showPopup(context, title: L.t('logout'), message: L.t('logout_confirm'), icon: Icons.logout_rounded, color: AppColors.red, primary: L.t('logout'), secondary: L.t('cancel'));
    if (ok != true || !mounted) return;
    final auth = context.read<AuthProvider>();
    await withLoader(context, () => auth.logout());
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(fadeRoute(const LoginScreen()), (r) => false);
  }

  void _push(Widget page) => Navigator.of(context).push(slideRoute(page));

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    context.watch<LangProvider>();
    final u = auth.user ?? {};
    final name = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
    final groups = <List<dynamic>>[
      [
        [Icons.edit_rounded, AppColors.blue, 'edit_profile', () => _push(const EditProfileScreen())],
        [Icons.photo_camera_rounded, AppColors.sky, 'change_photo', _photo],
        [Icons.lock_reset_rounded, AppColors.orange, 'change_password', () => _push(const ChangePasswordScreen())],
      ],
      [
        [Icons.bar_chart_rounded, AppColors.green, 'my_stats', () => _push(const StatsScreen())],
        [Icons.history_edu_rounded, AppColors.deep, 'my_history', () => _push(const ContestListScreen(tab: 'completed'))],
        [Icons.account_balance_wallet_rounded, AppColors.gold, 'nav_wallet', () => widget.onGoTab(3)],
        [Icons.receipt_long_rounded, AppColors.blue, 'withdrawal_history', () => _push(const WithdrawalHistoryScreen())],
        [Icons.card_giftcard_rounded, AppColors.orange, 'refer_earn', () => _push(const ReferralScreen())],
        [Icons.notifications_rounded, AppColors.red, 'notifications', () => _push(const NotificationsScreen())],
      ],
      [
        [Icons.translate_rounded, AppColors.deep, 'language_settings', () => _push(const LanguageScreen(fromSettings: true))],
        [Icons.support_agent_rounded, AppColors.green, 'help_support', () => _push(const SupportScreen())],
        [Icons.privacy_tip_rounded, AppColors.blue, 'privacy_policy', () => _push(const InfoPageScreen(type: 'privacy'))],
        [Icons.gavel_rounded, AppColors.dim, 'terms', () => _push(const InfoPageScreen(type: 'terms'))],
        [Icons.info_rounded, AppColors.sky, 'about_us', () => _push(const InfoPageScreen(type: 'about'))],
      ],
    ];
    Widget stat(String label, String v, IconData icon, Color color) => Expanded(
          child: AppCard(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            child: Column(children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 6),
              FittedBox(fit: BoxFit.scaleDown, child: Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17))),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.dim, fontSize: 10.5)),
            ]),
          ),
        );
    return RefreshIndicator(
      edgeOffset: 120,
      onRefresh: () => auth.refreshUser(),
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(bottom: 120), children: [
        Container(
          padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 22, 20, 26),
          decoration: BoxDecoration(gradient: AppColors.darkGrad, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)), boxShadow: [BoxShadow(color: AppColors.blue.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 10))]),
          child: Column(children: [
            Stack(children: [
              Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white), child: Avatar(url: u['avatar_url']?.toString(), name: (u['username'] ?? '').toString(), radius: 50)),
              Positioned(right: 0, bottom: 0, child: Pressable(onTap: _photo, child: Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(gradient: AppColors.goldGrad, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)), child: const Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white)))),
            ]),
            const SizedBox(height: 12),
            Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
            Text('@${u['username'] ?? ''}', style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 10),
            Pressable(
              onTap: () => copyText(context, (u['player_id'] ?? '').toString()),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(99)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [Text('${context.tr('player_id')}: ${u['player_id'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Colors.white)), const SizedBox(width: 6), const Icon(Icons.copy_rounded, size: 14, color: Colors.white70)]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [stat(context.tr('matches_played'), '${u['total_matches'] ?? 0}', Icons.sports_esports_rounded, AppColors.blue), const SizedBox(width: 8), stat(context.tr('matches_won'), '${u['total_wins'] ?? 0}', Icons.emoji_events_rounded, AppColors.gold), const SizedBox(width: 8), stat(context.tr('kills'), '${u['total_kills'] ?? 0}', Icons.gps_fixed_rounded, AppColors.red)])),
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Row(children: [stat(context.tr('winning_coins'), fmtCoins(u['total_winning_coins']), Icons.monetization_on_rounded, AppColors.green), const SizedBox(width: 8), stat(context.tr('win_percent'), '${u['win_percentage'] ?? 0}%', Icons.percent_rounded, AppColors.deep)])),
        AppCard(
          margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Column(children: [
            InfoRow(context.tr('mobile'), (u['mobile'] ?? '').toString()),
            InfoRow(context.tr('gmail'), (u['email'] ?? '').toString()),
            InfoRow(context.tr('registered_on'), fmtDate(u['registered_at'])),
            InfoRow(context.tr('account_status'), '', trailing: StatusChip(u['status'] == 'active' ? 'success' : 'failed')),
          ]),
        ),
        for (final g in groups)
          AppCard(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              for (final m in g)
                Pressable(
                  onTap: m[3] as VoidCallback,
                  scale: 0.98,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(children: [
                      Container(width: 40, height: 40, decoration: BoxDecoration(color: (m[1] as Color).withOpacity(0.13), borderRadius: BorderRadius.circular(14)), child: Icon(m[0] as IconData, size: 21, color: m[1] as Color)),
                      const SizedBox(width: 14),
                      Expanded(child: Text(context.tr(m[2] as String), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5))),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.dim),
                    ]),
                  ),
                ),
            ]),
          ),
        AppCard(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          onTap: _logout,
          child: Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: AppColors.red.withOpacity(0.13), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.logout_rounded, size: 21, color: AppColors.red)),
            const SizedBox(width: 14),
            Expanded(child: Text(context.tr('logout'), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.red))),
          ]),
        ),
      ]),
    );
  }
}
