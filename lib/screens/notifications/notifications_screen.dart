import 'package:flutter/material.dart';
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
      _loading = true;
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
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((n['title'] ?? '').toString(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(fmtDateTime(n['created_at']), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
          const SizedBox(height: 14),
          Text((n['message'] ?? '').toString(), style: const TextStyle(height: 1.5, color: Colors.white70)),
          const SizedBox(height: 10),
        ]),
      ),
    );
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
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('notifications')), actions: [
        if (_items.any((n) => n['is_read'] != true)) TextButton(onPressed: _markAll, child: Text(context.tr('mark_all_read'))),
      ]),
      body: _loading
          ? const Center(child: RotatingLogo(size: 60))
          : _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? EmptyState(text: context.tr('no_notifications'), icon: Icons.notifications_off_outlined)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(top: 6, bottom: 24),
                        itemCount: _items.length,
                        itemBuilder: (_, i) {
                          final n = _items[i];
                          final unread = n['is_read'] != true;
                          return GlassCard(
                            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            onTap: () => _open(n),
                            gradient: unread ? LinearGradient(colors: [AppColors.purple.withOpacity(0.22), AppColors.blue.withOpacity(0.1)]) : null,
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(gradient: AppColors.grad, shape: BoxShape.circle), child: Icon(_icon((n['type'] ?? '').toString()), size: 18)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(children: [
                                    Expanded(child: Text((n['title'] ?? '').toString(), style: TextStyle(fontWeight: unread ? FontWeight.w900 : FontWeight.w600))),
                                    if (unread) Container(width: 9, height: 9, decoration: const BoxDecoration(color: AppColors.blue, shape: BoxShape.circle)),
                                  ]),
                                  const SizedBox(height: 3),
                                  Text((n['message'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 13)),
                                  const SizedBox(height: 4),
                                  Text(fmtDateTime(n['created_at']), style: const TextStyle(color: AppColors.textDim, fontSize: 11)),
                                ]),
                              ),
                            ]),
                          );
                        },
                      ),
                    ),
    );
  }
}
