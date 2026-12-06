import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';
import '../contests/my_contests_tab.dart';
import '../language_screen.dart';
import '../notifications/notifications_screen.dart';
import '../wallet/withdrawal_history_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'info_page_screen.dart';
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
      if (mounted) toast(context, e.text, error: true);
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(L.t('logout')),
        content: Text(L.t('logout_confirm'), style: const TextStyle(color: AppColors.textDim)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(L.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(L.t('logout'), style: const TextStyle(color: AppColors.red))),
        ],
      ),
    );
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
    final menu = <List<dynamic>>[
      [Icons.edit_rounded, 'edit_profile', () => _push(const EditProfileScreen())],
      [Icons.photo_camera_rounded, 'change_photo', _photo],
      [Icons.lock_reset_rounded, 'change_password', () => _push(const ChangePasswordScreen())],
      [Icons.bar_chart_rounded, 'my_stats', () => _push(const StatsScreen())],
      [Icons.history_edu_rounded, 'my_history', () => _push(const MyHistoryScreen())],
      [Icons.account_balance_wallet_rounded, 'nav_wallet', () => widget.onGoTab(3)],
      [Icons.receipt_long_rounded, 'withdrawal_history', () => _push(const WithdrawalHistoryScreen())],
      [Icons.notifications_rounded, 'notifications', () => _push(const NotificationsScreen())],
      [Icons.translate_rounded, 'language_settings', () => _push(const LanguageScreen(fromSettings: true))],
      [Icons.support_agent_rounded, 'help_support', () => _push(const SupportScreen())],
      [Icons.privacy_tip_rounded, 'privacy_policy', () => _push(const InfoPageScreen(type: 'privacy'))],
      [Icons.gavel_rounded, 'terms', () => _push(const InfoPageScreen(type: 'terms'))],
      [Icons.info_rounded, 'about_us', () => _push(const InfoPageScreen(type: 'about'))],
    ];
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => auth.refreshUser(),
        child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(bottom: 24), children: [
          const SizedBox(height: 16),
          Center(
            child: Stack(children: [
              Avatar(url: u['avatar_url']?.toString(), name: (u['username'] ?? '').toString(), radius: 52),
              Positioned(
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: _photo,
                  child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(gradient: AppColors.grad, shape: BoxShape.circle, border: Border.all(color: AppColors.bg, width: 3)), child: const Icon(Icons.camera_alt_rounded, size: 16)),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Center(child: Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900))),
          Center(child: Text('@${u['username'] ?? ''}', style: const TextStyle(color: AppColors.textDim))),
          const SizedBox(height: 8),
          Center(
            child: GestureDetector(
              onTap: () => copyText(context, (u['player_id'] ?? '').toString()),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.07), borderRadius: BorderRadius.circular(99)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('${context.tr('player_id')}: ${u['player_id'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(width: 6),
                  const Icon(Icons.copy_rounded, size: 14, color: AppColors.textDim),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: Row(children: [
              _stat(context.tr('matches_played'), '${u['total_matches'] ?? 0}', Icons.sports_esports_rounded, AppColors.blue),
              const SizedBox(width: 8),
              _stat(context.tr('matches_won'), '${u['total_wins'] ?? 0}', Icons.emoji_events_rounded, AppColors.gold),
              const SizedBox(width: 8),
              _stat(context.tr('kills'), '${u['total_kills'] ?? 0}', Icons.gps_fixed_rounded, AppColors.red),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(children: [
              _stat(context.tr('winning_coins'), fmtCoins(u['total_winning_coins']), Icons.monetization_on_rounded, AppColors.green),
              const SizedBox(width: 8),
              _stat(context.tr('win_percent'), '${u['win_percentage'] ?? 0}%', Icons.percent_rounded, AppColors.purple),
            ]),
          ),
          GlassCard(
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(children: [
              InfoRow(context.tr('mobile'), (u['mobile'] ?? '').toString()),
              InfoRow(context.tr('gmail'), (u['email'] ?? '').toString()),
              InfoRow(context.tr('registered_on'), fmtDate(u['registered_at'])),
              InfoRow(context.tr('account_status'), '', trailing: StatusChip(u['status'] == 'active' ? 'success' : 'failed')),
            ]),
          ),
          const SizedBox(height: 14),
          for (final m in menu)
            GlassCard(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              onTap: m[2] as VoidCallback,
              child: Row(children: [
                Icon(m[0] as IconData, size: 22, color: AppColors.purple),
                const SizedBox(width: 14),
                Expanded(child: Text(context.tr(m[1] as String), style: const TextStyle(fontWeight: FontWeight.w600))),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textDim),
              ]),
            ),
          GlassCard(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            onTap: _logout,
            child: Row(children: [
              const Icon(Icons.logout_rounded, size: 22, color: AppColors.red),
              const SizedBox(width: 14),
              Expanded(child: Text(context.tr('logout'), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.red))),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _stat(String label, String v, IconData icon, Color color) => Expanded(
        child: GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 6),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim, fontSize: 10.5)),
          ]),
        ),
      );
}
