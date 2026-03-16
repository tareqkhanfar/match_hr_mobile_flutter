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
import 'employee_directory_screen.dart';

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
      final monthStart =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
      final results = await Future.wait([
        _api
            .getList('Attendance',
                fields: ['name', 'status', 'attendance_date'],
                filters: [
                  ['employee', '=', eid],
                  ['attendance_date', '>=', monthStart]
                ],
                limitPageLength: 50)
            .catchError((_) async => <dynamic>[]),
        _api
            .getList('Leave Application',
                fields: ['name', 'status'],
                filters: [['employee', '=', eid]],
                limitPageLength: 10)
            .catchError((_) async => <dynamic>[]),
        _api
            .getList('Expense Claim',
                fields: ['name', 'status'],
                filters: [['employee', '=', eid]],
                limitPageLength: 10)
            .catchError((_) async => <dynamic>[]),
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
                  blurRadius: 16,
                  offset: const Offset(0, -4))
            ]),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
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
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
            color: sel
                ? AppTheme.primary.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon,
              color: sel ? AppTheme.primary : AppTheme.textLight, size: 24),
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
    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.primary,
      child: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 150,
          pinned: true,
          backgroundColor: AppTheme.primary,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                    AppTheme.primaryDark,
                    AppTheme.primary,
                    Color(0xFF1A6FB5)
                  ])),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.2),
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
                          const Spacer(),
                          Stack(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const NotificationsScreen())),
                                icon: const Icon(Icons.notifications_outlined,
                                    color: Colors.white),
                              ),
                              if (_unreadCount > 0)
                                Positioned(
                                  right: 6, top: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(color: AppTheme.error, shape: BoxShape.circle),
                                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                    child: Text('$_unreadCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                                  ),
                                ),
                            ],
                          ),
                        ]),
                        const SizedBox(height: 12),
                        Text(_greeting(l),
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: 0.7))),
                        Text(auth.employeeName,
                            style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ]),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 20),
            SectionHeader(title: l.t('quickActions')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.8,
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
                          MaterialPageRoute(
                              builder: (_) => const ExpenseScreen()))),
                  QuickActionTile(
                      icon: Icons.account_balance_wallet,
                      label: l.t('salary'),
                      color: AppTheme.accent,
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(
                              builder: (_) => const SalaryScreen()))),
                  QuickActionTile(
                      icon: Icons.task_alt_rounded,
                      label: l.t('tasks'),
                      color: AppTheme.primaryDark,
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(
                              builder: (_) => const TasksScreen()))),
                  QuickActionTile(
                      icon: Icons.bar_chart_rounded,
                      label: l.t('reports'),
                      color: AppTheme.accentDark,
                      onTap: () => setState(() => _idx = 3)),
                  QuickActionTile(
                      icon: Icons.schedule,
                      label: l.t('shifts'),
                      color: AppTheme.info,
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(
                              builder: (_) => const ShiftScreen()))),
                  QuickActionTile(
                      icon: Icons.people_outline,
                      label: l.t('employeeDirectory'),
                      color: const Color(0xFF7C4DFF),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(
                              builder: (_) => const EmployeeDirectoryScreen()))),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SectionHeader(title: l.t('thisMonth')),
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()))
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    InfoCard(
                        icon: Icons.check_circle_outline,
                        title: l.t('present'),
                        value: '${_stats['present'] ?? 0}',
                        iconColor: AppTheme.success),
                    InfoCard(
                        icon: Icons.cancel_outlined,
                        title: l.t('absent'),
                        value: '${_stats['absent'] ?? 0}',
                        iconColor: AppTheme.error),
                    InfoCard(
                        icon: Icons.pending_actions,
                        title: l.t('pendingLeaves'),
                        value: '${_stats['leaves'] ?? 0}',
                        iconColor: AppTheme.warning),
                    InfoCard(
                        icon: Icons.receipt,
                        title: l.t('draftExpenses'),
                        value: '${_stats['expenses'] ?? 0}',
                        iconColor: AppTheme.accentOrange),
                  ],
                ),
              ),
            if (!_loading) _attendanceChart(l),
            const SizedBox(height: 20),
            SectionHeader(
              title: l.t('recentUpdates'),
              actionText: l.t('seeAll'),
              onAction: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen())),
            ),
            if (_notifs.isEmpty)
              Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                      child: Text(l.t('noRecentNotifications'),
                          style: const TextStyle(color: AppTheme.textSecondary))))
            else
              ...List.generate(
                  _notifs.length > 3 ? 3 : _notifs.length, (i) {
                final n = _notifs[i];
                return ListTile(
                  leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: AppTheme.info.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.notifications_outlined,
                          color: AppTheme.info, size: 20)),
                  title: Text(n['subject'] ?? l.t('notification'),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                      AppLocalizations.of(context).timeAgo(n['creation']),
                      style: const TextStyle(fontSize: 12)),
                  dense: true,
                );
              }),
            const SizedBox(height: 100),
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

  Widget _attendanceChart(AppLocalizations l) {
    final present = (_stats['present'] ?? 0) as int;
    final absent = (_stats['absent'] ?? 0) as int;
    final onLeave = (_stats['onLeave'] ?? 0) as int;
    final halfDay = (_stats['halfDay'] ?? 0) as int;
    final total = present + absent + onLeave + halfDay;
    if (total == 0) return const SizedBox.shrink();

    final sections = <PieChartSectionData>[
      if (present > 0)
        PieChartSectionData(
          value: present.toDouble(),
          color: AppTheme.success,
          title: '$present',
          radius: 32,
          titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      if (absent > 0)
        PieChartSectionData(
          value: absent.toDouble(),
          color: AppTheme.error,
          title: '$absent',
          radius: 32,
          titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      if (onLeave > 0)
        PieChartSectionData(
          value: onLeave.toDouble(),
          color: AppTheme.info,
          title: '$onLeave',
          radius: 32,
          titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      if (halfDay > 0)
        PieChartSectionData(
          value: halfDay.toDouble(),
          color: AppTheme.warning,
          title: '$halfDay',
          radius: 32,
          titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
        ),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title: l.t('attendanceBreakdown')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.dividerColor),
          ),
          child: Row(children: [
            SizedBox(
              width: 130,
              height: 130,
              child: PieChart(PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 36,
                sections: sections,
              )),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (present > 0) _legendRow(l.t('present'), present, total, AppTheme.success),
                  if (absent > 0) const SizedBox(height: 10),
                  if (absent > 0) _legendRow(l.t('absent'), absent, total, AppTheme.error),
                  if (onLeave > 0) const SizedBox(height: 10),
                  if (onLeave > 0) _legendRow(l.t('onLeave'), onLeave, total, AppTheme.info),
                  if (halfDay > 0) const SizedBox(height: 10),
                  if (halfDay > 0) _legendRow(l.t('halfDay'), halfDay, total, AppTheme.warning),
                ],
              ),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _legendRow(String label, int count, int total, Color color) {
    final pct = total > 0 ? (count / total * 100).round() : 0;
    return Row(children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary))),
      Text('$count ($pct%)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
    ]);
  }
}
