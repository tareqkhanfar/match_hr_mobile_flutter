import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _api = ErpNextApiService();
  bool _loading = true;
  List<dynamic> _tasks = [];
  // Filter uses English keys (matching ERPNext values)
  String _filter = 'All';

  static const List<String> _statusKeys = [
    'Open', 'Working', 'Pending Review', 'Overdue', 'Completed', 'Cancelled',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _tasks = await _api
          .getMyTasks(context.read<AuthProvider>().employeeId, limit: 50);
    } catch (e) {
      debugPrint('Tasks: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  List<dynamic> get _filtered =>
      _filter == 'All' ? _tasks : _tasks.where((t) => t['status'] == _filter).toList();

  Color _prioColor(String? p) {
    switch (p?.toLowerCase()) {
      case 'urgent': return AppTheme.error;
      case 'high': return AppTheme.accentOrange;
      case 'medium': return AppTheme.warning;
      case 'low': return AppTheme.success;
      default: return AppTheme.textLight;
    }
  }

  Future<void> _updateStatus(String name, String status) async {
    final l = AppLocalizations.of(context);
    try {
      await _api.updateDoc('Task', name, {'status': status});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${l.t('updateStatus')}: ${l.localizeStatus(status)}'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating));
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${l.t('error')}: $e'),
            backgroundColor: AppTheme.error));
      }
    }
  }

  void _showDetail(Map<String, dynamic> t) {
    final l = AppLocalizations.of(context);
    final statusLabels = l.taskStatusLabels;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (ctx, sc) => SingleChildScrollView(
          controller: sc,
          padding: const EdgeInsets.all(24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
                child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: AppTheme.dividerColor,
                        borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                  child: Text(t['subject'] ?? 'Task',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w700))),
              StatusBadge(
                  status: t['status'] ?? 'Open',
                  localizedLabel: l.localizeStatus(t['status'])),
            ]),
            const SizedBox(height: 16),
            if (t['project'] != null)
              _drow(Icons.folder_outlined, l.t('project'), t['project']),
            _drow(Icons.flag_outlined, l.t('priority'), t['priority'] ?? 'Medium'),
            if (t['exp_end_date'] != null)
              _drow(Icons.event, l.t('dueDate'),
                  DateHelper.formatDate(t['exp_end_date'])),
            if (t['description'] != null &&
                t['description'].toString().isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(l.t('description'),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                  t['description']
                      .toString()
                      .replaceAll(RegExp(r'<[^>]*>'), ''),
                  style: const TextStyle(
                      fontSize: 13, color: AppTheme.textSecondary)),
            ],
            const SizedBox(height: 24),
            Text(l.t('updateStatus'),
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _statusKeys
                  .map((s) => ChoiceChip(
                        label: Text(statusLabels[s] ?? s),
                        selected: t['status'] == s,
                        selectedColor:
                            AppTheme.primary.withValues(alpha: 0.15),
                        onSelected: (_) {
                          Navigator.pop(ctx);
                          _updateStatus(t['name'], s);
                        },
                      ))
                  .toList(),
            ),
            const SizedBox(height: 32),
          ]),
        ),
      ),
    );
  }

  Widget _drow(IconData ic, String label, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(ic, size: 18, color: AppTheme.textSecondary),
          const SizedBox(width: 10),
          Text('$label: ',
              style: const TextStyle(
                  fontSize: 13, color: AppTheme.textSecondary)),
          Text(v,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final statusLabels = l.taskStatusLabels;
    final allFilters = ['All', ..._statusKeys];

    return Scaffold(
      appBar: AppBar(
          title: Text(l.t('myTasks')), automaticallyImplyLeading: false),
      body: Column(children: [
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: allFilters.map((s) {
              final act = _filter == s;
              final label = s == 'All' ? l.t('all') : (statusLabels[s] ?? s);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: act,
                  selectedColor: AppTheme.primary.withValues(alpha: 0.15),
                  labelStyle: TextStyle(
                      color: act ? AppTheme.primary : AppTheme.textSecondary,
                      fontWeight: act ? FontWeight.w700 : FontWeight.w400,
                      fontSize: 12),
                  onSelected: (_) => setState(() => _filter = s),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.task_alt,
                        title: l.t('noTasks'),
                        subtitle: l.t('tasksAssignedHere'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final t = _filtered[i];
                          final pc = _prioColor(t['priority']);
                          return InkWell(
                            onTap: () => _showDetail(t),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: AppTheme.dividerColor)),
                              child: Row(children: [
                                Container(
                                    width: 4,
                                    height: 44,
                                    decoration: BoxDecoration(
                                        color: pc,
                                        borderRadius:
                                            BorderRadius.circular(2))),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(t['subject'] ?? 'Task',
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 4),
                                        Row(children: [
                                          if (t['project'] != null) ...[
                                            const Icon(Icons.folder_outlined,
                                                size: 12,
                                                color: AppTheme.textSecondary),
                                            const SizedBox(width: 4),
                                            Flexible(
                                                child: Text(t['project'],
                                                    style: const TextStyle(
                                                        fontSize: 11,
                                                        color: AppTheme
                                                            .textSecondary),
                                                    overflow:
                                                        TextOverflow.ellipsis)),
                                            const SizedBox(width: 10),
                                          ],
                                          if (t['exp_end_date'] != null) ...[
                                            const Icon(Icons.schedule,
                                                size: 12,
                                                color: AppTheme.textSecondary),
                                            const SizedBox(width: 4),
                                            Text(
                                                DateHelper.formatDate(
                                                    t['exp_end_date']),
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppTheme
                                                        .textSecondary)),
                                          ],
                                        ]),
                                      ]),
                                ),
                                StatusBadge(
                                    status: t['status'] ?? 'Open',
                                    localizedLabel: l.localizeStatus(t['status']),
                                    fontSize: 10),
                              ]),
                            ),
                          );
                        }),
          ),
        ),
      ]),
    );
  }
}
