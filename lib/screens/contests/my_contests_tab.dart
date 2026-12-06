import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n.dart';
import '../../widgets/common.dart';
import 'contest_widgets.dart';

class MyContestsTab extends StatefulWidget {
  const MyContestsTab({super.key});
  @override
  State<MyContestsTab> createState() => _MyContestsTabState();
}

class _MyContestsTabState extends State<MyContestsTab> {
  String _tab = 'upcoming';
  int _reload = 0;

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Row(children: [Text(context.tr('my_contest'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900))]),
        ),
        ContestTabs(value: _tab, onChanged: (v) => setState(() => _tab = v)),
        const SizedBox(height: 12),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              setState(() => _reload++);
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [MyContestList(key: ValueKey('$_tab$_reload'), tab: _tab)],
            ),
          ),
        ),
      ]),
    );
  }
}

/// Full-screen version, opened from Profile > My Tournament History
class MyHistoryScreen extends StatelessWidget {
  const MyHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('my_history'))),
      body: ListView(padding: const EdgeInsets.only(top: 8, bottom: 24), children: const [MyContestList(tab: 'completed')]),
    );
  }
}
