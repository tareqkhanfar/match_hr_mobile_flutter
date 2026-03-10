import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _api = ErpNextApiService();
  bool _loading = true, _checking = false;
  List<dynamic> _log = [];
  Map<String, dynamic>? _today;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final eid = context.read<AuthProvider>().employeeId;
      final today = DateTime.now().toIso8601String().split('T')[0];
      final now = DateTime.now();
      final monthStart =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
      final todayList = await _api.getList('Attendance',
          fields: ['name', 'status', 'attendance_date'],
          filters: [
            ['employee', '=', eid],
            ['attendance_date', '=', today]
          ],
          limitPageLength: 1);
      if (todayList.isNotEmpty) _today = todayList[0];
      _log = await _api.getList('Attendance',
          fields: ['name', 'status', 'attendance_date'],
          filters: [
            ['employee', '=', eid],
            ['attendance_date', '>=', monthStart]
          ],
          orderBy: 'attendance_date desc',
          limitPageLength: 31);
    } catch (e) {
      debugPrint('Attendance: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _checkin(String type) async {
    final l = AppLocalizations.of(context);
    setState(() => _checking = true);
    try {
      await _api.createDoc('Employee Checkin', {
        'employee': context.read<AuthProvider>().employeeId,
        'log_type': type,
        'time': DateTime.now().toIso8601String()
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                type == 'IN' ? l.t('checkedInSuccess') : l.t('checkedOutSuccess')),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating));
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${l.t('error')}: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating));
      }
    }
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
          title: Text(l.t('attendance')), automaticallyImplyLeading: false),
      body: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppTheme.primary, Color(0xFF1A6FB5)]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8))
                  ]),
              child: Column(children: [
                Text(l.t('today'),
                    style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.7))),
                const SizedBox(height: 4),
                Text(
                    DateHelper.formatDate(
                        DateTime.now().toIso8601String().split('T')[0]),
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(
                      _today != null
                          ? l.localizeStatus(_today!['status'])
                          : l.t('notMarked'),
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
                const SizedBox(height: 24),
                Row(children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _checking ? null : () => _checkin('IN'),
                      icon: _checking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.login_rounded, size: 20),
                      label: Text(l.t('checkInBtn')),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _checking ? null : () => _checkin('OUT'),
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: Text(l.t('checkOutBtn')),
                      style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.2),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14))),
                    ),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: l.t('thisMonth')),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_log.isEmpty)
              EmptyState(
                  icon: Icons.event_busy,
                  title: l.t('noRecords'),
                  subtitle: l.t('attendanceRecordsHere'))
            else
              ...List.generate(_log.length, (i) {
                final r = _log[i];
                final status = r['status'] ?? 'Unknown';
                final color = AppTheme.getStatusColor(status);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.dividerColor)),
                  child: Row(children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12)),
                      child: Center(
                          child: Text(
                              r['attendance_date'] != null
                                  ? DateTime.parse(r['attendance_date'])
                                      .day
                                      .toString()
                                  : '-',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: color))),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateHelper.formatDate(r['attendance_date']),
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600)),
                          ]),
                    ),
                    StatusBadge(
                        status: status,
                        localizedLabel: l.localizeStatus(status)),
                  ]),
                );
              }),
            const SizedBox(height: 80),
          ]),
        ),
      ),
    );
  }
}
