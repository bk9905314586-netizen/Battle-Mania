import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../contests/contest_widgets.dart';
import '../notifications/notifications_screen.dart';
import '../profile/referral_screen.dart';
import '../tournaments/tournament_list_screen.dart';

class HomeTab extends StatefulWidget {
  final void Function(int) onGoTab;
  const HomeTab({super.key, required this.onGoTab});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  int _reload = 0;
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _loadUnread();
    context.read<AuthProvider>().refreshUser().catchError((_) {});
  }

  Future<void> _loadUnread() async {
    try {
      final d = await Api.get('notifications/list.php', q: {'limit': 1});
      if (mounted) setState(() => _unread = toI(d['unread_count']));
    } catch (_) {}
  }

  Future<void> _refresh() async {
    setState(() => _reload++);
    _loadUnread();
    try {
      await context.read<AuthProvider>().refreshUser();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    context.watch<LangProvider>();
    return RefreshIndicator(
      color: AppColors.blue,
      edgeOffset: 120,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          _header(context, auth),
          const SizedBox(height: 18),
          AsyncBody<List<Map<String, dynamic>>>(
            key: ValueKey('b$_reload'),
            skeleton: const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Shimmer(child: SkeletonBox(height: 160, radius: 28))),
            load: () async => asList((await Api.get('banners/list.php'))['items']),
            builder: (c, items) => items.isEmpty ? const DefaultBanner() : BannerSlider(items: items),
          ),
          SectionTitle(context.tr('my_contest')),
          _contestTiles(context),
          SectionTitle(context.tr('categories')),
          AsyncBody<List<Map<String, dynamic>>>(
            key: ValueKey('cat$_reload'),
            skeleton: const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Shimmer(child: Row(children: [Expanded(child: SkeletonBox(height: 130, radius: 22)), SizedBox(width: 10), Expanded(child: SkeletonBox(height: 130, radius: 22)), SizedBox(width: 10), Expanded(child: SkeletonBox(height: 130, radius: 22))]))),
            load: () async => asList((await Api.get('categories/list.php'))['items']),
            builder: (c, items) => items.isEmpty ? EmptyState(text: c.tr('no_categories'), icon: Icons.category_rounded) : _grid(items),
          ),
          const SizedBox(height: 22),
          FadeSlide(
            index: 3,
            child: AppCard(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              gradient: AppColors.goldGrad,
              shadow: [BoxShadow(color: AppColors.gold.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 10))],
              onTap: () => Navigator.of(context).push(slideRoute(const ReferralScreen())),
              child: Row(children: [
                Container(width: 56, height: 56, decoration: BoxDecoration(color: Colors.white.withOpacity(0.28), shape: BoxShape.circle), child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 30)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.tr('refer_earn'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)), const SizedBox(height: 2), Text(context.tr('refer_home_sub'), style: const TextStyle(color: Colors.white, fontSize: 12.5))])),
                const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 18),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, AuthProvider auth) {
    final top = MediaQuery.of(context).padding.top;
    final name = auth.username;
    return Container(
      padding: EdgeInsets.fromLTRB(18, top + 14, 18, 22),
      decoration: BoxDecoration(gradient: AppColors.darkGrad, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)), boxShadow: [BoxShadow(color: AppColors.blue.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 10))]),
      child: Stack(children: [
        Positioned(right: -30, top: -50, child: Container(width: 140, height: 140, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.09)))),
        Row(children: [
          const BrandLogo(size: 50, glow: false),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(AppConfig.appName.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 16)),
              const SizedBox(height: 2),
              Row(children: [
                const Icon(Icons.person_rounded, color: Colors.white70, size: 14),
                const SizedBox(width: 3),
                Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600))),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          Pressable(
            onTap: () async {
              await Navigator.of(context).push(slideRoute(const NotificationsScreen()));
              _loadUnread();
            },
            child: Stack(clipBehavior: Clip.none, children: [
              Container(width: 44, height: 44, decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle), child: const Icon(Icons.notifications_rounded, size: 23, color: Colors.white)),
              if (_unread > 0)
                Positioned(right: -2, top: -3, child: Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: AppColors.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)), child: Text(_unread > 9 ? '9+' : '$_unread', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.white)))),
            ]),
          ),
          const SizedBox(width: 10),
          Pressable(
            onTap: () => widget.onGoTab(3),
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 12, offset: const Offset(0, 4))]),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const CoinIcon(size: 28),
                const SizedBox(width: 7),
                Text(fmtCoins(auth.balance), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppColors.ink)),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _contestTiles(BuildContext context) {
    Widget tile(String tab, IconData icon, Gradient g, int i) => Expanded(
          child: FadeSlide(
            index: i,
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              onTap: () => Navigator.of(context).push(slideRoute(ContestListScreen(tab: tab))),
              child: Column(children: [
                Container(width: 56, height: 56, decoration: BoxDecoration(gradient: g, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: (g as LinearGradient).colors.last.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))]), child: Icon(icon, color: Colors.white, size: 28)),
                const SizedBox(height: 10),
                Text(context.tr(tab), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
              ]),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        tile('upcoming', Icons.event_available_rounded, AppColors.grad, 0),
        const SizedBox(width: 10),
        tile('ongoing', Icons.sports_esports_rounded, const LinearGradient(colors: [Color(0xFFFFB84D), Color(0xFFFF7A1A)], begin: Alignment.topLeft, end: Alignment.bottomRight), 1),
        const SizedBox(width: 10),
        tile('completed', Icons.emoji_events_rounded, AppColors.greenGrad, 2),
      ]),
    );
  }

  Widget _grid(List<Map<String, dynamic>> items) {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 320 ? 3 : 2;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: items.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.82),
        itemBuilder: (_, i) {
          final cat = items[i];
          return FadeSlide(
            index: i,
            child: Pressable(
              onTap: () => Navigator.of(context).push(slideRoute(TournamentListScreen(categoryId: toI(cat['id']), title: (cat['name'] ?? '').toString()))),
              child: Container(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: AppColors.shadowSm),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(fit: StackFit.expand, children: [
                    Img(cat['image_url']?.toString(), radius: 0),
                    DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Colors.black.withOpacity(0.78)], begin: Alignment.center, end: Alignment.bottomCenter))),
                    Positioned(left: 8, right: 8, bottom: 10, child: Text((cat['name'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Colors.white))),
                  ]),
                ),
              ),
            ),
          );
        },
      );
    });
  }
}

/// Shown when the admin has not added any banner yet.
class DefaultBanner extends StatelessWidget {
  const DefaultBanner({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF60B5FF), Color(0xFF1560E8)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(28), boxShadow: AppColors.shadow),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(children: [
          Positioned(right: -30, bottom: -40, child: Icon(Icons.sports_esports_rounded, size: 190, color: Colors.white.withOpacity(0.16))),
          Positioned(left: -40, top: -50, child: Container(width: 150, height: 150, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.1)))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Badge2(context.tr('tagline'), color: Colors.white),
              const SizedBox(height: 10),
              SizedBox(width: 220, child: Text(context.tr('default_banner_title'), style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, height: 1.2))),
              const SizedBox(height: 6),
              SizedBox(width: 220, child: Text(context.tr('default_banner_sub'), style: const TextStyle(color: Colors.white70, fontSize: 12.5))),
            ]),
          ),
        ]),
      ),
    );
  }
}

class BannerSlider extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  const BannerSlider({super.key, required this.items});
  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  final PageController _pc = PageController(viewportFraction: 0.92);
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_pc.hasClients || widget.items.length < 2) return;
      _pc.animateToPage((_page + 1) % widget.items.length, duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(
        height: 168,
        child: PageView.builder(
          controller: _pc,
          itemCount: widget.items.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) {
            final b = widget.items[i];
            return AnimatedScale(
              scale: i == _page ? 1 : 0.94,
              duration: const Duration(milliseconds: 350),
              child: Pressable(
                onTap: () => openLink(b['link_url']?.toString()),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: AppColors.shadow),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Stack(fit: StackFit.expand, children: [
                      Img(b['image_url']?.toString(), radius: 0, placeholder: Icons.campaign_rounded),
                      DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Colors.black.withOpacity(0.75)], begin: Alignment.topCenter, end: Alignment.bottomCenter))),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 14,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          Text((b['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
                          if ((b['description'] ?? '').toString().isNotEmpty) Text(b['description'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (int i = 0; i < widget.items.length; i++)
          AnimatedContainer(duration: const Duration(milliseconds: 300), margin: const EdgeInsets.symmetric(horizontal: 3), width: i == _page ? 22 : 7, height: 7, decoration: BoxDecoration(gradient: i == _page ? AppColors.grad : null, color: i == _page ? null : const Color(0xFFC9DDF5), borderRadius: BorderRadius.circular(99))),
      ]),
    ]);
  }
}
