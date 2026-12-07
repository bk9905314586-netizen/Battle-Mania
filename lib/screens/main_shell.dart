import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'contests/contest_widgets.dart';
import 'home/home_tab.dart';
import 'leaderboard/leaderboard_tab.dart';
import 'profile/profile_tab.dart';
import 'wallet/wallet_tab.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final List<int> _ver = [0, 0, 0, 0, 0];

  void go(int i) {
    setState(() {
      if (i != _index) _ver[i]++; // reload data when a tab is opened
      _index = i;
    });
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    final tabs = <Widget>[
      HomeTab(key: ValueKey('h${_ver[0]}'), onGoTab: go),
      MyContestsTab(key: ValueKey('c${_ver[1]}')),
      LeaderboardTab(key: ValueKey('l${_ver[2]}')),
      WalletTab(key: ValueKey('w${_ver[3]}')),
      ProfileTab(key: ValueKey('p${_ver[4]}'), onGoTab: go),
    ];
    final items = <List<dynamic>>[
      [Icons.home_rounded, 'nav_home'],
      [Icons.sports_esports_rounded, 'nav_contest'],
      [Icons.leaderboard_rounded, 'nav_leaderboard'],
      [Icons.account_balance_wallet_rounded, 'nav_wallet'],
      [Icons.person_rounded, 'nav_profile'],
    ];
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) go(0);
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: AppColors.bg,
        body: GradientBg(
          child: IndexedStack(
            index: _index,
            children: [
              for (int i = 0; i < tabs.length; i++) AnimatedOpacity(opacity: i == _index ? 1 : 0, duration: const Duration(milliseconds: 300), child: tabs[i]),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: const [BoxShadow(color: Color(0x332F8CFF), blurRadius: 30, offset: Offset(0, 12))]),
            child: Row(children: [
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: Pressable(
                    onTap: () => go(i),
                    scale: 0.9,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(gradient: i == _index ? AppColors.grad : null, borderRadius: BorderRadius.circular(23), boxShadow: i == _index ? [BoxShadow(color: AppColors.blue.withOpacity(0.35), blurRadius: 14, offset: const Offset(0, 6))] : null),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        AnimatedScale(scale: i == _index ? 1.12 : 1, duration: const Duration(milliseconds: 280), child: Icon(items[i][0] as IconData, size: 24, color: i == _index ? Colors.white : AppColors.dim)),
                        const SizedBox(height: 3),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: FittedBox(fit: BoxFit.scaleDown, child: Text(L.t(items[i][1] as String), maxLines: 1, style: TextStyle(fontSize: 10.5, fontWeight: i == _index ? FontWeight.w900 : FontWeight.w600, color: i == _index ? Colors.white : AppColors.dim))),
                        ),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
