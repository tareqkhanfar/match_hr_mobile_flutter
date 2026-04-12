import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _api = ErpNextApiService();
  bool _loading = true;
  List<dynamic> _notifs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _notifs = await _api.getNotifications(limit: 50);
    } catch (e) {
      debugPrint('Notif: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _markAllRead() async {
    try {
      await _api.markAllNotificationsAsRead();
      _load();
    } catch (e) {
      debugPrint('Mark all read: $e');
    }
  }

  Future<void> _markRead(String name, int index) async {
    try {
      await _api.markNotificationAsRead(name);
      setState(() {
        _notifs[index] = {..._notifs[index] as Map<String, dynamic>, 'read': 1};
      });
    } catch (e) {
      debugPrint('Mark read: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final hasUnread = _notifs.any((n) => n['read'] != 1);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('notifications')),
        actions: [
          if (hasUnread)
            TextButton.icon(
              onPressed: _markAllRead,
              icon: const Icon(Icons.done_all, color: Colors.white, size: 18),
              label: Text(l.t('markAllRead'),
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _notifs.isEmpty
                ? EmptyState(
                    icon: Icons.notifications_none,
                    title: l.t('noNotifications'),
                    subtitle: l.t('allCaughtUp'))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _notifs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final n = _notifs[i];
                      final read = n['read'] == 1;
                      return Container(
                        color: read
                            ? Colors.transparent
                            : AppTheme.primary.withValues(alpha: 0.03),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: read
                                    ? AppTheme.surface
                                    : AppTheme.info.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12)),
                            child: Icon(
                                read
                                    ? Icons.notifications_outlined
                                    : Icons.notifications_active,
                                color: read ? AppTheme.textLight : AppTheme.info,
                                size: 20),
                          ),
                          title: Text(stripHtml(n['subject']).isNotEmpty ? stripHtml(n['subject']) : l.t('notification'),
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: read
                                      ? FontWeight.w400
                                      : FontWeight.w600),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(l.timeAgo(n['creation']),
                                style: const TextStyle(
                                    fontSize: 12, color: AppTheme.textLight)),
                          ),
                          trailing: !read
                              ? Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                      color: AppTheme.info,
                                      shape: BoxShape.circle))
                              : null,
                          onTap: !read
                              ? () => _markRead(n['name'] ?? '', i)
                              : null,
                        ),
                      );
                    }),
      ),
    );
  }
}
