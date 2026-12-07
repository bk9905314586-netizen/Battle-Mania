import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    try {
      final d = await Api.get('notifications/list.php', q: {'limit': 50});
      if (!mounted) return;
      setState(() {
        _items = asList(d['items']);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.text;
        _loading = false;
      });
    }
  }

  Future<void> _markAll() async {
    try {
      await Api.post('notifications/read.php', {'all': true});
      if (!mounted) return;
      setState(() {
        for (final n in _items) {
          n['is_read'] = true;
        }
      });
    } on ApiException catch (e) {
      if (mounted) toast(context, e.text, error: true);
    }
  }

  Future<void> _open(Map<String, dynamic> n) async {
    if (n['is_read'] != true) {
      setState(() {
        n['is_read'] = true;
      });
      try {
        await Api.post('notifications/read.php', {'id': n['id']});
      } catch (_) {}
    }
    if (!mounted) return;
    showPopup(context, title: (n['title'] ?? '').toString(), message: '${(n['message'] ?? '')}\n\n${fmtDateTime(n['created_at'])}', icon: _icon((n['type'] ?? '').toString()));
  }

  IconData _icon(String t) {
    switch (t) {
      case 'tournament':
        return Icons.emoji_events_rounded;
      case 'match_reminder':
        return Icons.alarm_rounded;
      case 'match_result':
        return Icons.flag_rounded;
      case 'winning':
        return Icons.military_tech_rounded;
      case 'deposit':
        return Icons.south_west_rounded;
      case 'withdrawal':
        return Icons.north_east_rounded;
      default:
        return Icons.campaign_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LangProvider>();
    final hasUnread = _items.any((n) => n['is_read'] != true);
    return AppScaffold(
      title: context.tr('notifications'),
      actions: [if (hasUnread) Pressable(onTap: _markAll, child: Padding(padding: const EdgeInsets.all(10), child: Icon(Icons.done_all_rounded, color: AppColors.blue)))],
      body: _loading
          ? const SkeletonList(count: 4, height: 84)
          : _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? EmptyState(text: context.tr('no_notifications'), icon: Icons.notifications_off_outlined)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(top: 6, bottom: 30),
                        itemCount: _items.length,
                        itemBuilder: (_, i) {
                          final n = _items[i];
                          final unread = n['is_read'] != true;
                          return FadeSlide(
                            index: i,
                            child: AppCard(
                              margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                              onTap: () => _open(n),
                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Container(width: 46, height: 46, decoration: BoxDecoration(gradient: unread ? AppColors.grad : null, color: unread ? null : const Color(0xFFEAF3FF), borderRadius: BorderRadius.circular(16)), child: Icon(_icon((n['type'] ?? '').toString()), size: 22, color: unread ? Colors.white : AppColors.blue)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(children: [Expanded(child: Text((n['title'] ?? '').toString(), style: TextStyle(fontWeight: unread ? FontWeight.w900 : FontWeight.w700))), if (unread) Container(width: 9, height: 9, decoration: const BoxDecoration(color: AppColors.blue, shape: BoxShape.circle))]),
                                    const SizedBox(height: 3),
                                    Text((n['message'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.dim, fontSize: 13)),
                                    const SizedBox(height: 4),
                                    Text(fmtDateTime(n['created_at']), style: const TextStyle(color: AppColors.dim, fontSize: 11)),
                                  ]),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
