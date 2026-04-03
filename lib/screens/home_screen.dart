import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import 'attendance_screen.dart';
import 'leave_screen.dart';
import 'expense_screen.dart';
import 'salary_screen.dart';
import 'tasks_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'reports_screen.dart';
import 'shift_screen.dart';
import 'advance_screen.dart';
import 'employee_directory_screen.dart';
import 'overtime_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _idx = 0;
  final _api = ErpNextApiService();
  Map<String, dynamic> _stats = {};
  bool _loading = true;
  List<dynamic> _notifs = [];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthProvider>();
      final eid = auth.employeeId;
      if (eid.isEmpty) {
        setState(() => _loading = false);
        return;
      }
      final now = DateTime.now();
      final monthStart = '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
      final results = await Future.wait([
        _api.getList('Attendance',
            fields: ['name', 'status', 'attendance_date'],
            filters: [
              ['employee', '=', eid],
              ['attendance_date', '>=', monthStart]
            ],
            limitPageLength: 50).catchError((_) async => <dynamic>[]),
        _api.getList('Leave Application',
            fields: ['name', 'status'],
            filters: [['employee', '=', eid]],
            limitPageLength: 10).catchError((_) async => <dynamic>[]),
        _api.getList('Expense Claim',
            fields: ['name', 'status'],
            filters: [['employee', '=', eid]],
            limitPageLength: 10).catchError((_) async => <dynamic>[]),
        _api.getNotifications(limit: 5).catchError((_) async => <dynamic>[]),
        _api.getUnreadNotificationsCount().catchError((_) => 0),
      ]);
      final att = results[0] as List<dynamic>;
      _notifs = results[3] as List<dynamic>;
      _unreadCount = results[4] as int;
      final leaveResults = results[1] as List<dynamic>;
      final expenseResults = results[2] as List<dynamic>;
      _stats = {
        'present': att.where((a) => a['status'] == 'Present').length,
        'absent': att.where((a) => a['status'] == 'Absent').length,
        'onLeave': att.where((a) => a['status'] == 'On Leave').length,
        'halfDay': att.where((a) => a['status'] == 'Half Day').length,
        'leaves': leaveResults.where((l) => l['status'] == 'Open').length,
        'expenses': expenseResults.where((e) => e['status'] == 'Draft').length,
      };
    } catch (e) {
      debugPrint('Dashboard error: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pages = [
      _dashboard(l),
      const AttendanceScreen(),
      const LeaveScreen(),
      const ReportsScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: pages[_idx],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, -2))
            ]),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _nav(Icons.dashboard_rounded, l.t('home'), 0),
                _nav(Icons.fingerprint_rounded, l.t('attendance'), 1),
                _nav(Icons.event_note_rounded, l.t('leaves'), 2),
                _nav(Icons.bar_chart_rounded, l.t('reports'), 3),
                _nav(Icons.person_rounded, l.t('profile'), 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _nav(IconData icon, String label, int i) {
    final sel = _idx == i;
    return InkWell(
      onTap: () => setState(() => _idx = i),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
            color: sel ? AppTheme.primary.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(10)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: sel ? AppTheme.primary : AppTheme.textLight, size: 22),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                  color: sel ? AppTheme.primary : AppTheme.textLight)),
        ]),
      ),
    );
  }

  Widget _dashboard(AppLocalizations l) {
    final auth = context.watch<AuthProvider>();
    final now = DateTime.now();
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final dateStr = '${now.day} ${months[now.month - 1]} ${now.year}';

    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.primary,
      child: CustomScrollView(slivers: [
        // ── Header ──────────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Container(
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.primaryDark, AppTheme.primary])),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Row(children: [
                  // Avatar
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14)),
                    child: Center(
                      child: Text(
                        auth.employeeName.isNotEmpty
                            ? auth.employeeName[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Name + greeting
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_greeting(l),
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.75))),
                      Text(auth.employeeName,
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  // Date + notification
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Stack(children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                        onPressed: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                        icon: const Icon(Icons.notifications_outlined,
                            color: Colors.white, size: 22),
                      ),
                      if (_unreadCount > 0)
                        Positioned(
                          right: 2, top: 2,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                                color: AppTheme.error, shape: BoxShape.circle),
                            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                            child: Text('$_unreadCount',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                                textAlign: TextAlign.center),
                          ),
                        ),
                    ]),
                    Text(dateStr,
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.7))),
                  ]),
                ]),
              ),
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // ── Stats row ───────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _loading
                  ? const Center(
                      child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: CircularProgressIndicator()))
                  : Row(children: [
                      _statChip(l.t('present'), _stats['present'] ?? 0, AppTheme.success),
                      const SizedBox(width: 10),
                      _statChip(l.t('absent'), _stats['absent'] ?? 0, AppTheme.error),
                      const SizedBox(width: 10),
                      _statChip(l.t('onLeave'), _stats['onLeave'] ?? 0, AppTheme.info),
                      const SizedBox(width: 10),
                      _statChip(l.t('halfDay'), _stats['halfDay'] ?? 0, AppTheme.warning),
                    ]),
            ),

            // ── Attendance Pie Chart ─────────────────────────────────────────
            if (!_loading) _attendanceChart(l),

            // ── Quick Actions ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(l.t('quickActions'),
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.82,
                children: [
                  QuickActionTile(
                      icon: Icons.fingerprint,
                      label: l.t('checkIn'),
                      color: AppTheme.success,
                      onTap: () => setState(() => _idx = 1)),
                  QuickActionTile(
                      icon: Icons.beach_access,
                      label: l.t('applyLeave'),
                      color: AppTheme.info,
                      onTap: () => setState(() => _idx = 2)),
                  QuickActionTile(
                      icon: Icons.receipt_long,
                      label: l.t('expenses'),
                      color: AppTheme.accentOrange,
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ExpenseScreen()))),
                  QuickActionTile(
                      icon: Icons.account_balance_wallet,
                      label: l.t('salary'),
                      color: AppTheme.accent,
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const SalaryScreen()))),
                  QuickActionTile(
                      icon: Icons.task_alt_rounded,
                      label: l.t('tasks'),
                      color: AppTheme.primaryDark,
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const TasksScreen()))),
                  QuickActionTile(
                      icon: Icons.schedule,
                      label: l.t('shifts'),
                      color: AppTheme.info,
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ShiftScreen()))),
                  QuickActionTile(
                      icon: Icons.savings_outlined,
                      label: l.t('advances'),
                      color: AppTheme.accentDark,
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const AdvanceScreen()))),
                  QuickActionTile(
                      icon: Icons.people_outline,
                      label: l.t('employeeDirectory'),
                      color: const Color(0xFF7C4DFF),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const EmployeeDirectoryScreen()))),
                  QuickActionTile(
                      icon: Icons.more_time_rounded,
                      label: l.t('overtime'),
                      color: const Color(0xFF7C3AED),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const OvertimeScreen()))),
                ],
              ),
            ),

            // ── Recent Notifications ─────────────────────────────────────────
            if (_notifs.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l.t('recentUpdates'),
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary)),
                      TextButton(
                          onPressed: () => Navigator.push(context,
                              MaterialPageRoute(
                                  builder: (_) => const NotificationsScreen())),
                          style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                          child: Text(l.t('seeAll'),
                              style: const TextStyle(
                                  fontSize: 13, color: AppTheme.primaryLight))),
                    ]),
              ),
              ...List.generate(_notifs.length > 3 ? 3 : _notifs.length, (i) {
                final n = _notifs[i];
                final isRead = (n['read'] == 1 || n['read'] == true);
                return Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.dividerColor)),
                  child: Row(children: [
                    Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: isRead
                                ? Colors.transparent
                                : AppTheme.primary,
                            shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    const Icon(Icons.notifications_outlined,
                        color: AppTheme.info, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(n['subject'] ?? l.t('notification'),
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: isRead ? FontWeight.w500 : FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        Text(AppLocalizations.of(context).timeAgo(n['creation']),
                            style: const TextStyle(
                                fontSize: 11, color: AppTheme.textSecondary)),
                      ]),
                    ),
                  ]),
                );
              }),
            ],

            const SizedBox(height: 24),
          ]),
        ),
      ]),
    );
  }

  String _greeting(AppLocalizations l) {
    final h = DateTime.now().hour;
    if (h < 12) return l.t('goodMorning');
    if (h < 17) return l.t('goodAfternoon');
    return l.t('goodEvening');
  }

  // Compact horizontal stat chips replacing the 2×2 InfoCard grid
  Widget _statChip(String label, int value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.2))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$value',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _attendanceChart(AppLocalizations l) {
    final present = (_stats['present'] ?? 0) as int;
    final absent = (_stats['absent'] ?? 0) as int;
    final onLeave = (_stats['onLeave'] ?? 0) as int;
    final halfDay = (_stats['halfDay'] ?? 0) as int;
    final total = present + absent + onLeave + halfDay;
    if (total == 0) return const SizedBox.shrink();

    final sections = <PieChartSectionData>[
      if (present > 0)
        PieChartSectionData(value: present.toDouble(), color: AppTheme.success,
            title: '$present', radius: 28,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
      if (absent > 0)
        PieChartSectionData(value: absent.toDouble(), color: AppTheme.error,
            title: '$absent', radius: 28,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
      if (onLeave > 0)
        PieChartSectionData(value: onLeave.toDouble(), color: AppTheme.info,
            title: '$onLeave', radius: 28,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
      if (halfDay > 0)
        PieChartSectionData(value: halfDay.toDouble(), color: AppTheme.warning,
            title: '$halfDay', radius: 28,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.dividerColor)),
        child: Row(children: [
          SizedBox(
            width: 110,
            height: 110,
            child: PieChart(PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 30,
                sections: sections)),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(l.t('attendanceBreakdown'),
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary)),
                const SizedBox(height: 8),
                if (present > 0) _legendRow(l.t('present'), present, total, AppTheme.success),
                if (absent > 0) _legendRow(l.t('absent'), absent, total, AppTheme.error),
                if (onLeave > 0) _legendRow(l.t('onLeave'), onLeave, total, AppTheme.info),
                if (halfDay > 0) _legendRow(l.t('halfDay'), halfDay, total, AppTheme.warning),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _legendRow(String label, int count, int total, Color color) {
    final pct = total > 0 ? (count / total * 100).round() : 0;
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary))),
        Text('$count ($pct%)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}
