import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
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
import 'settings_screen.dart';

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
  late DateTime _dashMonth;  // selected month for dashboard stats

  @override
  void initState() {
    super.initState();
    _dashMonth = DateTime.now();
    // Apply default tab after first frame (settings may not be ready yet)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyDefaultTab();
      _load();
    });
  }

  void _applyDefaultTab() {
    final settings = context.read<SettingsProvider>();
    final tab = settings.defaultTab;
    // Compute index without calling _buildTabs (which would call context.watch)
    int idx = 0;
    if (tab == 'attendance' && settings.isVisible(AppSection.attendance)) {
      idx = 1; // home=0, att=1
    } else if (tab == 'leaves' && settings.isVisible(AppSection.leaves)) {
      idx = 1 + (settings.isVisible(AppSection.attendance) ? 1 : 0);
    } else if (tab == 'profile') {
      idx = 99; // sentinel — clamped to last tab in build
    }
    if (mounted) setState(() => _idx = idx);
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final eid = context.read<AuthProvider>().employeeId;
      if (eid.isEmpty) { setState(() => _loading = false); return; }
      final monthStr = '${_dashMonth.year}-${_dashMonth.month.toString().padLeft(2, '0')}';
      final results = await Future.wait([
        _api.getCheckinSummary(eid, month: monthStr)
            .catchError((_) async => <String, dynamic>{}),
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
      final checkinData = results[0] as Map<String, dynamic>;
      final summary = (checkinData['summary'] as Map<String, dynamic>?) ?? {};
      _notifs = results[3] as List<dynamic>;
      _unreadCount = results[4] as int;
      final leaveR = results[1] as List<dynamic>;
      final expR   = results[2] as List<dynamic>;
      _stats = {
        'present': summary['present'] ?? 0,
        'absent':  summary['absent']  ?? 0,
        'onLeave': summary['on_leave'] ?? 0,
        'halfDay': summary['half_day'] ?? 0,
        'lateEntries': summary['late_entries'] ?? 0,
        'earlyExits': summary['early_exits'] ?? 0,
        'totalHours': summary['total_working_hours'] ?? 0.0,
        'avgHours': (summary['total_working_hours'] != null && summary['present'] != null && (summary['present'] as num) > 0)
            ? (summary['total_working_hours'] as num) / (summary['present'] as num)
            : 0.0,
        'leaves':  leaveR.where((l) => l['status'] == 'Open').length,
        'expenses': expR.where((e) => e['status'] == 'Draft').length,
      };
    } catch (e) {
      debugPrint('Dashboard error: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  // ── Build tab key list (no widgets — safe to call anywhere) ─────────────
  List<String> _tabKeys(SettingsProvider s) {
    return [
      'home',
      if (s.isVisible(AppSection.attendance)) 'att',
      if (s.isVisible(AppSection.leaves))     'lv',
      if (s.isVisible(AppSection.reports))    'rep',
      'prf',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = context.watch<SettingsProvider>();
    final keys = _tabKeys(s);
    final safeIdx = _idx.clamp(0, keys.length - 1);
    final activeKey = keys[safeIdx];

    // Resolve body widget from active key
    Widget body;
    switch (activeKey) {
      case 'att': body = const AttendanceScreen(); break;
      case 'lv':  body = const LeaveScreen();      break;
      case 'rep': body = const ReportsScreen();    break;
      case 'prf': body = const ProfileScreen();    break;
      default:    body = _dashboard(l);            break;
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12, offset: const Offset(0, -2))]),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _nav(Icons.dashboard_rounded, l.t('home'), 0, keys),
                if (s.isVisible(AppSection.attendance))
                  _nav(Icons.fingerprint_rounded, l.t('attendance'),
                      _keyIndex('att', keys), keys),
                if (s.isVisible(AppSection.leaves))
                  _nav(Icons.event_note_rounded, l.t('leaves'),
                      _keyIndex('lv', keys), keys),
                if (s.isVisible(AppSection.reports))
                  _nav(Icons.bar_chart_rounded, l.t('reports'),
                      _keyIndex('rep', keys), keys),
                _nav(Icons.person_rounded, l.t('profile'),
                    _keyIndex('prf', keys), keys),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int _keyIndex(String keyStr, List<String> keys) {
    final idx = keys.indexOf(keyStr);
    return idx < 0 ? 0 : idx;
  }

  Widget _nav(IconData icon, String label, int i, List<String> keys) {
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
          Text(label, style: TextStyle(
              fontSize: 10,
              fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
              color: sel ? AppTheme.primary : AppTheme.textLight)),
        ]),
      ),
    );
  }

  // ── Dashboard ─────────────────────────────────────────────────────────────
  Widget _dashboard(AppLocalizations l) {
    final auth  = context.watch<AuthProvider>();
    final s     = context.watch<SettingsProvider>();
    final now   = DateTime.now();
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final dateStr = '${now.day} ${months[now.month - 1]} ${now.year}';

    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.primary,
      child: CustomScrollView(slivers: [
        // Header
        SliverToBoxAdapter(child: Container(
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [AppTheme.primaryDark, AppTheme.primary])),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Row(children: [
                Container(
                  width: 46, height: 46,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14)),
                  child: Center(child: Text(
                    auth.employeeName.isNotEmpty ? auth.employeeName[0].toUpperCase() : 'U',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                  )),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_greeting(l), style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.75))),
                  Text(auth.employeeName,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ])),
                // Notification bell
                if (s.isVisible(AppSection.notifications))
                  Stack(children: [
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                      icon: const Icon(Icons.notifications_outlined, color: Colors.white, size: 22),
                    ),
                    if (_unreadCount > 0)
                      Positioned(right: 2, top: 2,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(color: AppTheme.error, shape: BoxShape.circle),
                          constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                          child: Text('$_unreadCount',
                              style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                              textAlign: TextAlign.center),
                        ),
                      ),
                  ]),
                // Settings icon
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  icon: const Icon(Icons.tune_rounded, color: Colors.white, size: 22),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(dateStr, style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.7))),
                ]),
              ]),
            ),
          ),
        )),

        SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Month picker
          if (s.isVisible(AppSection.dashStats) || s.isVisible(AppSection.dashChart))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left, color: AppTheme.primary),
                  onPressed: () {
                    setState(() => _dashMonth = DateTime(_dashMonth.year, _dashMonth.month - 1));
                    _load();
                  },
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _dashMonth,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                        initialDatePickerMode: DatePickerMode.year,
                      );
                      if (picked != null) {
                        setState(() => _dashMonth = DateTime(picked.year, picked.month));
                        _load();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(child: Text(
                        '${_monthName(_dashMonth.month, l)} ${_dashMonth.year}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.primary),
                      )),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right, color: AppTheme.primary),
                  onPressed: _dashMonth.year == DateTime.now().year && _dashMonth.month == DateTime.now().month
                      ? null
                      : () {
                          setState(() => _dashMonth = DateTime(_dashMonth.year, _dashMonth.month + 1));
                          _load();
                        },
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                ),
              ]),
            ),

          // Stats row
          if (s.isVisible(AppSection.dashStats))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _loading
                  ? const Center(child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: CircularProgressIndicator()))
                  : Row(children: [
                      _statChip(l.t('present'), _intStat('present'), AppTheme.success),
                      const SizedBox(width: 10),
                      _statChip(l.t('absent'),  _intStat('absent'), AppTheme.error),
                      const SizedBox(width: 10),
                      _statChip(l.t('onLeave'), _intStat('onLeave'), AppTheme.info),
                      const SizedBox(width: 10),
                      _statChip(l.t('halfDay'), _intStat('halfDay'), AppTheme.warning),
                    ]),
            ),

          // Pie chart
          if (s.isVisible(AppSection.dashChart) && !_loading)
            _attendanceChart(l),

          // Quick actions
          if (s.isVisible(AppSection.dashQuickActs)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(l.t('quickActions'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: _buildQuickActions(l, s),
            ),
          ],

          // Recent notifications
          if (s.isVisible(AppSection.dashNotifs) && _notifs.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(l.t('recentUpdates'), style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                TextButton(
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                    style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    child: Text(l.t('seeAll'),
                        style: const TextStyle(fontSize: 13, color: AppTheme.primaryLight))),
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
                      width: 8, height: 8,
                      decoration: BoxDecoration(
                          color: isRead ? Colors.transparent : AppTheme.primary,
                          shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  const Icon(Icons.notifications_outlined, color: AppTheme.info, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(stripHtml(n['subject']) .isNotEmpty ? stripHtml(n['subject']) : l.t('notification'),
                        style: TextStyle(fontSize: 13,
                            fontWeight: isRead ? FontWeight.w500 : FontWeight.w700),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(AppLocalizations.of(context).timeAgo(n['creation']),
                        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                  ])),
                ]),
              );
            }),
          ],

          const SizedBox(height: 24),
        ])),
      ]),
    );
  }

  Widget _buildQuickActions(AppLocalizations l, SettingsProvider s) {
    final tiles = <Widget>[
      if (s.isVisible(AppSection.attendance))
        QuickActionTile(
            icon: Icons.fingerprint,
            label: l.t('checkIn'),
            color: AppTheme.success,
            onTap: () => setState(() => _idx = _keyIndex('att', _tabKeys(s)))),
      if (s.isVisible(AppSection.leaves))
        QuickActionTile(
            icon: Icons.beach_access,
            label: l.t('applyLeave'),
            color: AppTheme.info,
            onTap: () => setState(() => _idx = _keyIndex('lv', _tabKeys(s)))),
      if (s.isVisible(AppSection.expenses))
        QuickActionTile(
            icon: Icons.receipt_long,
            label: l.t('expenses'),
            color: AppTheme.accentOrange,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ExpenseScreen()))),
      if (s.isVisible(AppSection.salary))
        QuickActionTile(
            icon: Icons.account_balance_wallet,
            label: l.t('salary'),
            color: AppTheme.accent,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SalaryScreen()))),
      if (s.isVisible(AppSection.tasks))
        QuickActionTile(
            icon: Icons.task_alt_rounded,
            label: l.t('tasks'),
            color: AppTheme.primaryDark,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const TasksScreen()))),
      if (s.isVisible(AppSection.shifts))
        QuickActionTile(
            icon: Icons.schedule,
            label: l.t('shifts'),
            color: AppTheme.info,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ShiftScreen()))),
      if (s.isVisible(AppSection.advances))
        QuickActionTile(
            icon: Icons.savings_outlined,
            label: l.t('advances'),
            color: AppTheme.accentDark,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AdvanceScreen()))),
      if (s.isVisible(AppSection.employeeDir))
        QuickActionTile(
            icon: Icons.people_outline,
            label: l.t('employeeDirectory'),
            color: const Color(0xFF7C4DFF),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const EmployeeDirectoryScreen()))),
      if (s.isVisible(AppSection.overtime))
        QuickActionTile(
            icon: Icons.more_time_rounded,
            label: l.t('overtime'),
            color: AppTheme.otPrimary,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const OvertimeScreen()))),
      // Settings tile always present
      QuickActionTile(
          icon: Icons.tune_rounded,
          label: l.t('settings'),
          color: AppTheme.textSecondary,
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()))),
    ];

    if (tiles.isEmpty) return const SizedBox.shrink();

    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.82,
      children: tiles,
    );
  }

  int _intStat(String key) => (_stats[key] is num) ? (_stats[key] as num).toInt() : 0;

  String _monthName(int month, AppLocalizations l) {
    const en = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const ar = ['', 'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    return l.isArabic ? ar[month] : en[month];
  }

  String _greeting(AppLocalizations l) {
    final h = DateTime.now().hour;
    if (h < 12) return l.t('goodMorning');
    if (h < 17) return l.t('goodAfternoon');
    return l.t('goodEvening');
  }

  Widget _statChip(String label, int value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.2))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$value', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
              maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _attendanceChart(AppLocalizations l) {
    final present = _intStat('present');
    final absent  = _intStat('absent');
    final onLeave = _intStat('onLeave');
    final halfDay = _intStat('halfDay');
    final total   = present + absent + onLeave + halfDay;
    if (total == 0) return const SizedBox.shrink();
    const ts = TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700);
    final sections = <PieChartSectionData>[
      if (present > 0) PieChartSectionData(value: present.toDouble(), color: AppTheme.success,  title: '$present', radius: 28, titleStyle: ts),
      if (absent  > 0) PieChartSectionData(value: absent.toDouble(),  color: AppTheme.error,    title: '$absent',  radius: 28, titleStyle: ts),
      if (onLeave > 0) PieChartSectionData(value: onLeave.toDouble(), color: AppTheme.info,     title: '$onLeave', radius: 28, titleStyle: ts),
      if (halfDay > 0) PieChartSectionData(value: halfDay.toDouble(), color: AppTheme.warning,  title: '$halfDay', radius: 28, titleStyle: ts),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.dividerColor)),
        child: Row(children: [
          SizedBox(width: 110, height: 110,
              child: PieChart(PieChartData(sectionsSpace: 2, centerSpaceRadius: 30, sections: sections))),
          const SizedBox(width: 20),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(l.t('attendanceBreakdown'),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            const SizedBox(height: 8),
            if (present > 0) _legendRow(l.t('present'), present, total, AppTheme.success),
            if (absent  > 0) _legendRow(l.t('absent'),  absent,  total, AppTheme.error),
            if (onLeave > 0) _legendRow(l.t('onLeave'), onLeave, total, AppTheme.info),
            if (halfDay > 0) _legendRow(l.t('halfDay'), halfDay, total, AppTheme.warning),
          ])),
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
