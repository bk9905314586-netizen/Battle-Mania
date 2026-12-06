import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api.dart';
import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../contests/contest_widgets.dart';
import '../notifications/notifications_screen.dart';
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
  String _contestTab = 'upcoming';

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
    final u = auth.user ?? {};
    context.watch<LangProvider>();
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.purple,
        backgroundColor: AppColors.card,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _header(u, auth.balance),
            AsyncBody<List<Map<String, dynamic>>>(
              key: ValueKey('b$_reload'),
              compact: true,
              load: () async => asList((await Api.get('banners/list.php'))['items']),
              builder: (c, items) => items.isEmpty ? const SizedBox() : BannerSlider(items: items),
            ),
            SectionTitle(context.tr('my_contest'), trailing: TextButton(onPressed: () => widget.onGoTab(1), child: Text(context.tr('view_all')))),
            ContestTabs(value: _contestTab, onChanged: (v) => setState(() => _contestTab = v)),
            const SizedBox(height: 10),
            MyContestList(key: ValueKey('mc$_contestTab$_reload'), tab: _contestTab, limit: 3),
            SectionTitle(context.tr('categories')),
            AsyncBody<List<Map<String, dynamic>>>(
              key: ValueKey('cat$_reload'),
              compact: true,
              load: () async => asList((await Api.get('categories/list.php'))['items']),
              builder: (c, items) => items.isEmpty ? EmptyState(text: context.tr('no_categories'), icon: Icons.category_rounded) : _grid(items),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(Map<String, dynamic> u, double balance) {
    final name = (u['username'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Column(children: [
        Row(children: [
          const BrandLogo(size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Text(AppConfig.appName.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16)),
          ),
          GestureDetector(
            onTap: () async {
              await Navigator.of(context).push(slideRoute(const NotificationsScreen()));
              _loadUnread();
            },
            child: Stack(clipBehavior: Clip.none, children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.07), shape: BoxShape.circle),
                child: const Icon(Icons.notifications_rounded, size: 22),
              ),
              if (_unread > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
                    child: Text(_unread > 9 ? '9+' : '$_unread', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800)),
                  ),
                ),
            ]),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => widget.onGoTab(3),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(color: AppColors.gold.withOpacity(0.15), borderRadius: BorderRadius.circular(99), border: Border.all(color: AppColors.gold.withOpacity(0.4))),
              child: CoinText(balance, size: 13),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          GestureDetector(
            onTap: () => widget.onGoTab(4),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.grad),
              child: CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.card,
                backgroundImage: (u['avatar_url'] != null) ? CachedNetworkImageProvider(u['avatar_url'].toString()) : null,
                child: u['avatar_url'] == null ? Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)) : null,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('welcome'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
              Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900), overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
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
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.8),
        itemBuilder: (_, i) {
          final cat = items[i];
          return GestureDetector(
            onTap: () => Navigator.of(context).push(slideRoute(TournamentListScreen(categoryId: toI(cat['id']), title: (cat['name'] ?? '').toString()))),
            child: Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white.withOpacity(0.1))),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(fit: StackFit.expand, children: [
                  Img(cat['image_url']?.toString(), radius: 0, placeholder: Icons.sports_esports_rounded),
                  Container(
                    decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Colors.black.withOpacity(0.85)], begin: Alignment.center, end: Alignment.bottomCenter)),
                  ),
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 8,
                    child: Text((cat['name'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                  ),
                ]),
              ),
            ),
          );
        },
      );
    });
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
      final next = (_page + 1) % widget.items.length;
      _pc.animateToPage(next, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pc.dispose();
    super.dispose();
  }

  Future<void> _open(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      const SizedBox(height: 8),
      SizedBox(
        height: 160,
        child: PageView.builder(
          controller: _pc,
          itemCount: widget.items.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) {
            final b = widget.items[i];
            return GestureDetector(
              onTap: () => _open(b['link_url']?.toString()),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(fit: StackFit.expand, children: [
                    Img(b['image_url']?.toString(), radius: 0, placeholder: Icons.campaign_rounded),
                    Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Colors.black.withOpacity(0.8)], begin: Alignment.topCenter, end: Alignment.bottomCenter))),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 12,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text((b['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                        if ((b['description'] ?? '').toString().isNotEmpty)
                          Text(b['description'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                      ]),
                    ),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (int i = 0; i < widget.items.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == _page ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(color: i == _page ? AppColors.purple : Colors.white24, borderRadius: BorderRadius.circular(99)),
          ),
      ]),
    ]);
  }
}
