import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paper.dart';

/// My tasks: filter tabs, one ruled sheet, a status stamp per task. Tapping a
/// task opens its slip in a bottom sheet where the status can be ticked.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _api = ErpNextApiService();
  bool _loading = true;
  List<dynamic> _tasks = [];
  String _filter = 'All';

  static const List<String> _statusKeys = [
    'Open', 'Working', 'Pending Review', 'Overdue', 'Completed', 'Cancelled',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      _tasks = await _api
          .getMyTasks(context.read<AuthProvider>().employeeId, limit: 50);
    } catch (e) {
      debugPrint('Tasks: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  List<dynamic> get _filtered => _filter == 'All'
      ? _tasks
      : _tasks.where((t) => t['status'] == _filter).toList();

  String? _priority(AppLocalizations l, String? p) {
    switch (p?.toLowerCase()) {
      case 'urgent':
        return l.t('tc.prioUrgent');
      case 'high':
        return l.t('tc.prioHigh');
      case 'low':
        return l.t('tc.prioLow');
      case 'medium':
        return l.t('tc.prioMedium');
    }
    return p;
  }

  Color _prioInk(PaperColors p, String? prio) {
    switch (prio?.toLowerCase()) {
      case 'urgent':
        return p.reject;
      case 'high':
        return p.pending;
      default:
        return p.muted;
    }
  }

  Future<void> _updateStatus(String name, String status) async {
    final l = AppLocalizations.of(context);
    try {
      await _api.updateTaskStatus(name, status);
      if (!mounted) return;
      AppSnackBar.success(
          context, l.tf('tc.taskMoved', {'s': l.localizeStatus(status)}));
      _load();
    } catch (e) {
      if (mounted) AppSnackBar.error(context, e);
    }
  }

  void _showDetail(Map<String, dynamic> t) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final labels = l.taskStatusLabels;
    final desc = stripHtml(t['description']);
    final due = Fmt.parse(t['exp_end_date']);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        expand: false,
        builder: (ctx, sc) => ListView(
          controller: sc,
          padding: EdgeInsets.fromLTRB(
              20, 0, 20, MediaQuery.paddingOf(ctx).bottom + 20),
          children: [
            SheetHeader(t['subject'] ?? l.t('tc.task'),
                size: 19,
                trailing: StatusBadge(
                    status: t['status'] ?? 'Open',
                    localizedLabel: l.localizeStatus(t['status']))),
            const SizedBox(height: 14),
            Wrap(spacing: 28, runSpacing: 12, children: [
              if ((t['project'] ?? '').toString().isNotEmpty)
                FactBlock(l.t('project'), t['project'].toString()),
              if (t['priority'] != null)
                FactBlock(l.t('priority'), _priority(l, t['priority']) ?? ''),
              if (due != null)
                FactBlock(l.t('dueDate'), l.dayMonth(due, year: true)),
            ]),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 16),
              PrintLabel(l.t('description')),
              const SizedBox(height: 4),
              Text(desc,
                  style: TextStyle(fontSize: 15, height: 1.5, color: p.ink)),
            ],
            const SizedBox(height: 20),
            PrintLabel(l.t('updateStatus')),
            const SizedBox(height: 4),
            for (var i = 0; i < _statusKeys.length; i++)
              TickRow(
                label: labels[_statusKeys[i]] ?? _statusKeys[i],
                checked: t['status'] == _statusKeys[i],
                last: i == _statusKeys.length - 1,
                onTap: () {
                  Navigator.pop(ctx);
                  if (t['status'] != _statusKeys[i]) {
                    _updateStatus(t['name'], _statusKeys[i]);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final labels = l.taskStatusLabels;
    final shown = _filtered;

    return Scaffold(
      appBar: AppBar(title: Text(l.t('myTasks'))),
      body: RefreshIndicator(
        onRefresh: _load,
        color: p.print,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            FilterTabs<String>(
              tabs: [
                ('All', l.t('tc.fAll')),
                for (final s in _statusKeys) (s, labels[s] ?? s),
              ],
              selected: _filter,
              onSelect: (s) => setState(() => _filter = s),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const PaperLoading()
            else if (shown.isEmpty)
              PaperSheet(
                  child: PaperEmpty(
                      title: l.t('noTasks'), hint: l.t('tasksAssignedHere')))
            else
              PaperSheet(
                child: Column(children: [
                  for (var i = 0; i < shown.length; i++)
                    _row(l, p, Map<String, dynamic>.from(shown[i]),
                        last: i == shown.length - 1),
                ]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(AppLocalizations l, PaperColors p, Map<String, dynamic> t,
      {required bool last}) {
    final due = Fmt.parse(t['exp_end_date']);
    final prio = t['priority'] as String?;
    final loudPrio = ['urgent', 'high'].contains(prio?.toLowerCase());
    final meta = <Widget>[
      if ((t['project'] ?? '').toString().isNotEmpty) MetaText(t['project']),
      if (due != null)
        MetaText(l.tf('tc.dueOn', {'d': l.dayMonth(due)}),
            color: t['status'] == 'Overdue' ? p.reject : null),
      if (loudPrio) MetaText(_priority(l, prio) ?? '', color: _prioInk(p, prio)),
    ];
    return RuledRow(
      last: last,
      onTap: () => _showDetail(t),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t['subject'] ?? l.t('tc.task'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: p.ink)),
            if (meta.isNotEmpty) ...[
              const SizedBox(height: 2),
              Wrap(spacing: 14, runSpacing: 2, children: meta),
            ],
          ]),
        ),
        const SizedBox(width: 10),
        StatusBadge(
            status: t['status'] ?? 'Open',
            localizedLabel: l.localizeStatus(t['status']),
            fontSize: 11),
      ]),
    );
  }
}
