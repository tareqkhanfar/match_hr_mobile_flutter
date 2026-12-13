import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paper.dart';

/// Notifications as ruled lines on one sheet. Unread lines carry a small ink
/// mark and bold text; tapping a line marks it read.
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
      if (!mounted) return;
      setState(() {
        _notifs = [
          for (final n in _notifs) {...(n as Map<String, dynamic>), 'read': 1}
        ];
      });
    } catch (e) {
      if (mounted) AppSnackBar.error(context, e);
    }
  }

  Future<void> _markRead(String name, int index) async {
    try {
      await _api.markNotificationAsRead(name);
      if (!mounted) return;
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
    final p = Paper.of(context);
    final unread = _notifs.where((n) => n['read'] != 1).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('notifications')),
        actions: [
          if (unread > 0)
            TextButton(onPressed: _markAllRead, child: Text(l.t('markAllRead'))),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: p.print,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            if (_loading)
              const PaperLoading()
            else if (_notifs.isEmpty)
              PaperSheet(
                  child: PaperEmpty(
                      title: l.t('noNotifications'), hint: l.t('allCaughtUp')))
            else
              PaperSheet(
                child: Column(children: [
                  for (var i = 0; i < _notifs.length; i++)
                    _row(context, l, p, i, last: i == _notifs.length - 1),
                ]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, AppLocalizations l, PaperColors p, int i,
      {required bool last}) {
    final n = _notifs[i];
    final read = n['read'] == 1;
    final subject = stripHtml(n['subject']);
    return Semantics(
      button: !read,
      label: read ? null : l.t('tc.unread'),
      child: RuledRow(
        last: last,
        onTap: read ? null : () => _markRead(n['name'] ?? '', i),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 16,
            child: read
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(width: 7, height: 7, color: p.print),
                  ),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(subject.isNotEmpty ? subject : l.t('notification'),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      fontWeight: read ? FontWeight.w400 : FontWeight.w600,
                      color: read ? p.muted : p.ink)),
              const SizedBox(height: 2),
              MetaText(l.timeAgo(n['creation'])),
            ]),
          ),
        ]),
      ),
    );
  }
}
