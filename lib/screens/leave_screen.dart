import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class LeaveScreen extends StatefulWidget {
  const LeaveScreen({super.key});
  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen>
    with SingleTickerProviderStateMixin {
  final _api = ErpNextApiService();
  late TabController _tab;
  bool _loading = true;
  List<dynamic> _apps = [];
  List<dynamic> _bals = [];
  List<String> _leaveTypes = [];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final eid = context.read<AuthProvider>().employeeId;
      final r = await Future.wait([
        _api.getList('Leave Application',
            fields: [
              'name', 'leave_type', 'from_date', 'to_date',
              'total_leave_days', 'status', 'description', 'posting_date'
            ],
            filters: [['employee', '=', eid]],
            orderBy: 'posting_date desc',
            limitPageLength: 30),
        _api.getList('Leave Allocation',
            fields: [
              'name', 'leave_type', 'total_leaves_allocated',
              'new_leaves_allocated', 'unused_leaves'
            ],
            filters: [
              ['employee', '=', eid],
              ['docstatus', '=', 1]
            ],
            limitPageLength: 20),
        _api.getLeaveTypes().catchError((_) => <String>[]),
      ]);
      _apps = r[0];
      _bals = r[1];
      _leaveTypes = List<String>.from(r[2]);
    } catch (e) {
      debugPrint('Leave: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  void _showApply() {
    final l = AppLocalizations.of(context);
    String? leaveType;
    DateTime? from, to;
    final reason = TextEditingController();
    bool half = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Text(l.t('applyForLeave'),
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close))
                  ]),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    value: leaveType,
                    decoration: InputDecoration(
                        labelText: l.t('leaveType'),
                        prefixIcon: const Icon(Icons.category_outlined)),
                    items: _leaveTypes
                        .map((type) => DropdownMenuItem(
                            value: type, child: Text(type)))
                        .toList(),
                    onChanged: (v) => set(() => leaveType = v),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today,
                        color: AppTheme.primary),
                    title: Text(from != null
                        ? DateHelper.formatDate(
                            from!.toIso8601String().split('T')[0])
                        : l.t('fromDate')),
                    onTap: () async {
                      final d = await showDatePicker(
                          context: ctx,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now()
                              .subtract(const Duration(days: 30)),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)));
                      if (d != null) set(() => from = d);
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_outlined,
                        color: AppTheme.primary),
                    title: Text(to != null
                        ? DateHelper.formatDate(
                            to!.toIso8601String().split('T')[0])
                        : l.t('toDate')),
                    onTap: () async {
                      final d = await showDatePicker(
                          context: ctx,
                          initialDate: from ?? DateTime.now(),
                          firstDate: from ?? DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)));
                      if (d != null) set(() => to = d);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.t('halfDay')),
                    value: half,
                    onChanged: (v) => set(() => half = v),
                    activeColor: AppTheme.primary,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: reason,
                    maxLines: 3,
                    decoration: InputDecoration(
                        labelText: l.t('reason'),
                        alignLabelWithHint: true),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => _submit(
                        leaveType: leaveType,
                        from: from,
                        to: to,
                        half: half,
                        reason: reason.text),
                    child: Text(l.t('submitApplication')),
                  ),
                ]),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(
      {String? leaveType,
      DateTime? from,
      DateTime? to,
      bool half = false,
      String? reason}) async {
    final l = AppLocalizations.of(context);
    if (leaveType == null || from == null || to == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.t('fillRequired'))));
      return;
    }
    Navigator.pop(context);
    try {
      await _api.createDoc('Leave Application', {
        'employee': context.read<AuthProvider>().employeeId,
        'leave_type': leaveType,
        'from_date': from.toIso8601String().split('T')[0],
        'to_date': to.toIso8601String().split('T')[0],
        'half_day': half ? 1 : 0,
        'description': reason ?? '',
        'status': 'Open'
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(l.t('leaveSubmitted')),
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('leaveManagement')),
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tab,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: [Tab(text: l.t('myLeaves')), Tab(text: l.t('balance'))],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _showApply,
          icon: const Icon(Icons.add),
          label: Text(l.t('applyLeaveBtn'))),
      body: TabBarView(controller: _tab, children: [
        RefreshIndicator(
          onRefresh: _load,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _apps.isEmpty
                  ? EmptyState(
                      icon: Icons.beach_access,
                      title: l.t('noLeaveApplications'),
                      subtitle: l.t('applyUsingButton'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      itemCount: _apps.length,
                      itemBuilder: (_, i) {
                        final lv = _apps[i];
                        final status = lv['status'] ?? 'Draft';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.dividerColor)),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Expanded(
                                      child: Text(lv['leave_type'] ?? 'Leave',
                                          style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700))),
                                  StatusBadge(
                                      status: status,
                                      localizedLabel:
                                          l.localizeStatus(status)),
                                ]),
                                const SizedBox(height: 10),
                                Row(children: [
                                  const Icon(Icons.calendar_today,
                                      size: 14,
                                      color: AppTheme.textSecondary),
                                  const SizedBox(width: 6),
                                  Text(
                                      '${DateHelper.formatDate(lv['from_date'])} — ${DateHelper.formatDate(lv['to_date'])}',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: AppTheme.textSecondary)),
                                ]),
                                const SizedBox(height: 6),
                                Row(children: [
                                  const Icon(Icons.timelapse,
                                      size: 14,
                                      color: AppTheme.textSecondary),
                                  const SizedBox(width: 6),
                                  Text(
                                      '${lv['total_leave_days'] ?? '-'} ${l.t('days')}',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600)),
                                ]),
                              ]),
                        );
                      }),
        ),
        RefreshIndicator(
          onRefresh: _load,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _bals.isEmpty
                  ? EmptyState(
                      icon: Icons.pie_chart,
                      title: l.t('noAllocations'),
                      subtitle: l.t('leaveBalanceHere'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _bals.length,
                      itemBuilder: (_, i) {
                        final b = _bals[i];
                        final alloc = double.tryParse(
                                b['total_leaves_allocated']?.toString() ??
                                    '0') ??
                            0;
                        final unused = double.tryParse(
                                b['unused_leaves']?.toString() ?? '0') ??
                            0;
                        final used = alloc - unused;
                        final prog = alloc > 0 ? used / alloc : 0.0;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.dividerColor)),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(b['leave_type'] ?? 'Leave',
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 14),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                      value: prog.clamp(0.0, 1.0),
                                      minHeight: 8,
                                      backgroundColor: AppTheme.surface,
                                      valueColor: AlwaysStoppedAnimation(
                                          prog > 0.8
                                              ? AppTheme.error
                                              : AppTheme.primary)),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _bstat(l.t('allocated'),
                                          alloc.toStringAsFixed(0)),
                                      _bstat(l.t('used'),
                                          used.toStringAsFixed(0)),
                                      _bstat(l.t('remaining'),
                                          unused.toStringAsFixed(0)),
                                    ]),
                              ]),
                        );
                      }),
        ),
      ]),
    );
  }

  Widget _bstat(String label, String v) => Column(children: [
        Text(v,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: AppTheme.textSecondary)),
      ]);
}
