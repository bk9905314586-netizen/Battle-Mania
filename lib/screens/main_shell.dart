import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import 'contests/my_contests_tab.dart';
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
      if (i != _index) _ver[i]++; // refresh data when a tab is opened again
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
    final items = [
      [Icons.home_rounded, L.t('nav_home')],
      [Icons.emoji_events_rounded, L.t('nav_contest')],
      [Icons.leaderboard_rounded, L.t('nav_leaderboard')],
      [Icons.account_balance_wallet_rounded, L.t('nav_wallet')],
      [Icons.person_rounded, L.t('nav_profile')],
    ];
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) go(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            for (int i = 0; i < tabs.length; i++)
              AnimatedOpacity(opacity: i == _index ? 1 : 0, duration: const Duration(milliseconds: 280), child: tabs[i]),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0E0E1C),
            border: Border(top: BorderSide(color: Colors.white.withOpacity(0.08))),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20)],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Row(children: [
                for (int i = 0; i < items.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => go(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          gradient: i == _index ? LinearGradient(colors: [AppColors.purple.withOpacity(0.3), AppColors.blue.withOpacity(0.2)]) : null,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(items[i][0] as IconData, size: 24, color: i == _index ? Colors.white : AppColors.textDim),
                          const SizedBox(height: 2),
                          Text(items[i][1] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10.5, fontWeight: i == _index ? FontWeight.w800 : FontWeight.w500, color: i == _index ? Colors.white : AppColors.textDim)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
