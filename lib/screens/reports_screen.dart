import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  final _api = ErpNextApiService();
  late TabController _tab;
  bool _loading = true;

  Map<String, int> _attSummary = {};
  List<dynamic> _attHistory = [];
  List<dynamic> _leaveBals = [];
  List<dynamic> _expenses = [];
  List<dynamic> _salarySlips = [];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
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
      if (eid.isEmpty) {
        setState(() => _loading = false);
        return;
      }
      final now = DateTime.now();
      final monthStart =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
      final sixMonthsAgo = DateTime(now.year, now.month - 5, 1);
      final sixStart =
          '${sixMonthsAgo.year}-${sixMonthsAgo.month.toString().padLeft(2, '0')}-01';

      final results = await Future.wait([
        _api.getList('Attendance',
            fields: ['name', 'status', 'attendance_date'],
            filters: [
              ['employee', '=', eid],
              ['attendance_date', '>=', monthStart],
            ],
            limitPageLength: 50).catchError((_) => <dynamic>[]),
        _api.getList('Leave Allocation',
            fields: [
              'name',
              'leave_type',
              'total_leaves_allocated',
              'unused_leaves',
              'new_leaves_allocated'
            ],
            filters: [
              ['employee', '=', eid],
              ['docstatus', '=', 1],
            ],
            limitPageLength: 20).catchError((_) => <dynamic>[]),
        _api.getList('Expense Claim',
            fields: [
              'name',
              'posting_date',
              'total_claimed_amount',
              'approval_status'
            ],
            filters: [['employee', '=', eid]],
            orderBy: 'posting_date desc',
            limitPageLength: 6).catchError((_) => <dynamic>[]),
        _api.getList('Salary Slip',
            fields: [
              'name',
              'posting_date',
              'net_pay',
              'gross_pay',
              'total_deduction'
            ],
            filters: [
              ['employee', '=', eid],
              ['posting_date', '>=', sixStart],
            ],
            orderBy: 'posting_date asc',
            limitPageLength: 6).catchError((_) => <dynamic>[]),
        _api.getList('Leave Application',
            fields: ['leave_type', 'total_leave_days'],
            filters: [
              ['employee', '=', eid],
              ['status', '=', 'Approved'],
              ['docstatus', '=', 1],
            ],
            limitPageLength: 100).catchError((_) => <dynamic>[]),
      ]);

      _attHistory = results[0];
      _expenses = results[2];
      _salarySlips = results[3];

      // Compute used leaves from approved Leave Applications
      final leaveApps = results[4];
      final Map<String, double> usedByType = {};
      for (final la in leaveApps) {
        final lt = la['leave_type']?.toString() ?? '';
        final days = double.tryParse(la['total_leave_days']?.toString() ?? '0') ?? 0;
        usedByType[lt] = (usedByType[lt] ?? 0) + days;
      }
      // Merge used days into leave allocations
      _leaveBals = results[1].map((b) {
        final lt = b['leave_type']?.toString() ?? '';
        return {...(b as Map<String, dynamic>), '_used': usedByType[lt] ?? 0.0};
      }).toList();

      _attSummary = {};
      for (final a in _attHistory) {
        final s = a['status']?.toString() ?? 'Unknown';
        _attSummary[s] = (_attSummary[s] ?? 0) + 1;
      }
    } catch (e) {
      debugPrint('Reports: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('reportsAnalytics')),
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tab,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: [
            Tab(text: l.t('attendance')),
            Tab(text: l.t('leaves')),
            Tab(text: l.t('financial')),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tab,
              children: [
                _attendanceTab(l),
                _leavesTab(l),
                _financialTab(l),
              ],
            ),
    );
  }

  // ── Attendance Tab ──────────────────────────────────────────────────────────

  Widget _attendanceTab(AppLocalizations l) {
    final present = _attSummary['Present'] ?? 0;
    final absent = _attSummary['Absent'] ?? 0;
    final onLeave = _attSummary['On Leave'] ?? 0;
    final halfDay = _attSummary['Half Day'] ?? 0;
    final total = present + absent + onLeave + halfDay;

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _card(
            title: l.t('thisMonthSummary'),
            child: total == 0
                ? _noData(l)
                : Column(children: [
                    SizedBox(
                      height: 200,
                      child: PieChart(PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 55,
                        sections: [
                          if (present > 0)
                            _pieSection(present, AppTheme.success),
                          if (absent > 0)
                            _pieSection(absent, AppTheme.error),
                          if (onLeave > 0)
                            _pieSection(onLeave, AppTheme.info),
                          if (halfDay > 0)
                            _pieSection(halfDay, AppTheme.warning),
                        ],
                      )),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 16,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        if (present > 0)
                          _legendChip(
                              l.t('present'), AppTheme.success, present, total),
                        if (absent > 0)
                          _legendChip(
                              l.t('absent'), AppTheme.error, absent, total),
                        if (onLeave > 0)
                          _legendChip(
                              l.t('onLeave'), AppTheme.info, onLeave, total),
                        if (halfDay > 0)
                          _legendChip(l.t('halfDay'), AppTheme.warning,
                              halfDay, total),
                      ],
                    ),
                  ]),
          ),
          const SizedBox(height: 16),
          _card(
            title: l.t('thisMonth'),
            child: total == 0
                ? _noData(l)
                : Column(children: [
                    Row(children: [
                      Expanded(child: _statTile(l.t('present'), present, AppTheme.success)),
                      const SizedBox(width: 12),
                      Expanded(child: _statTile(l.t('absent'), absent, AppTheme.error)),
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: _statTile(l.t('onLeave'), onLeave, AppTheme.info)),
                      const SizedBox(width: 12),
                      Expanded(child: _statTile(l.t('halfDay'), halfDay, AppTheme.warning)),
                    ]),
                  ]),
          ),
          const SizedBox(height: 80),
        ]),
      ),
    );
  }

  // ── Leaves Tab ──────────────────────────────────────────────────────────────

  Widget _leavesTab(AppLocalizations l) {
    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _card(
            title: l.t('leaveBalance'),
            child: _leaveBals.isEmpty
                ? _noData(l)
                : Column(
                    children: _leaveBals.map((b) {
                      final alloc = double.tryParse(
                              b['total_leaves_allocated']?.toString() ??
                                  '0') ??
                          0;
                      final used = (b['_used'] as double?) ?? 0.0;
                      final unused = (alloc - used).clamp(0.0, alloc);
                      final prog =
                          alloc > 0 ? (used / alloc).clamp(0.0, 1.0) : 0.0;
                      final color = prog > 0.8
                          ? AppTheme.error
                          : prog > 0.5
                              ? AppTheme.warning
                              : AppTheme.success;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                        child: Text(b['leave_type'] ?? '',
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600))),
                                    Text(
                                        '${used.toStringAsFixed(0)} / ${alloc.toStringAsFixed(0)} ${l.t('days')}',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: color,
                                            fontWeight: FontWeight.w600)),
                                  ]),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: prog,
                                  minHeight: 10,
                                  backgroundColor: AppTheme.surface,
                                  valueColor: AlwaysStoppedAnimation(color),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                        '${l.t('used')}: ${used.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textSecondary)),
                                    Text(
                                        '${l.t('remaining')}: ${unused.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textSecondary)),
                                  ]),
                            ]),
                      );
                    }).toList(),
                  ),
          ),
          if (_leaveBals.isNotEmpty) ...[
            const SizedBox(height: 16),
            _card(
              title: l.t('leaveBalanceChart'),
              child: SizedBox(
                height: 200,
                child: BarChart(BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: (_leaveBals.fold<double>(
                              0,
                              (max, b) {
                                final v = double.tryParse(
                                        b['total_leaves_allocated']
                                                ?.toString() ??
                                            '0') ??
                                    0;
                                return v > max ? v : max;
                              }) +
                          2),
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= _leaveBals.length) {
                          return const SizedBox.shrink();
                        }
                        final type =
                            (_leaveBals[idx]['leave_type'] ?? '').toString();
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                              type.length > 7 ? '${type.substring(0, 6)}.' : type,
                              style: const TextStyle(
                                  fontSize: 9,
                                  color: AppTheme.textSecondary)),
                        );
                      },
                    )),
                    leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, _) => Text('${v.toInt()}',
                          style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.textSecondary)),
                    )),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => const FlLine(
                        color: AppTheme.dividerColor, strokeWidth: 1),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(_leaveBals.length, (i) {
                    final b = _leaveBals[i];
                    final alloc = double.tryParse(
                            b['total_leaves_allocated']?.toString() ?? '0') ??
                        0;
                    final used = (b['_used'] as double?) ?? 0.0;
                    return BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                          toY: alloc,
                          color: AppTheme.primary.withValues(alpha: 0.25),
                          width: 18,
                          borderRadius: BorderRadius.circular(4)),
                      BarChartRodData(
                          toY: used,
                          color: AppTheme.primary,
                          width: 18,
                          borderRadius: BorderRadius.circular(4)),
                    ]);
                  }),
                )),
              ),
            ),
          ],
          const SizedBox(height: 80),
        ]),
      ),
    );
  }

  // ── Financial Tab ───────────────────────────────────────────────────────────

  Widget _financialTab(AppLocalizations l) {
    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (_salarySlips.isNotEmpty) ...[
            _card(
              title: l.t('salaryTrend'),
              child: SizedBox(
                height: 220,
                child: LineChart(LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => const FlLine(
                        color: AppTheme.dividerColor, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= _salarySlips.length) {
                          return const SizedBox.shrink();
                        }
                        final date =
                            _salarySlips[idx]['posting_date']?.toString() ??
                                '';
                        if (date.length >= 7) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(date.substring(5, 7),
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.textSecondary)),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    )),
                    leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      getTitlesWidget: (v, _) => Text(
                          '${(v / 1000).toStringAsFixed(0)}k',
                          style: const TextStyle(
                              fontSize: 9,
                              color: AppTheme.textSecondary)),
                    )),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(_salarySlips.length, (i) {
                        final pay = double.tryParse(
                                _salarySlips[i]['net_pay']?.toString() ??
                                    '0') ??
                            0;
                        return FlSpot(i.toDouble(), pay);
                      }),
                      isCurved: true,
                      color: AppTheme.primary,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.primary.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                )),
              ),
            ),
            const SizedBox(height: 16),
          ],
          _card(
            title: l.t('recentExpenses'),
            child: _expenses.isEmpty
                ? _noData(l)
                : Column(
                    children: _expenses.map((e) {
                      final amt = double.tryParse(
                              e['total_claimed_amount']?.toString() ?? '0') ??
                          0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.accentOrange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.receipt_outlined,
                                color: AppTheme.accentOrange, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(e['name'] ?? '',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  Text(
                                      DateHelper.formatDate(e['posting_date']),
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textSecondary)),
                                ]),
                          ),
                          Text(
                              DateHelper.formatCurrency(amt),
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700)),
                        ]),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 80),
        ]),
      ),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Widget _card({required String title, required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.dividerColor),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 16),
          child,
        ]),
      );

  Widget _noData(AppLocalizations l) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
            child: Text(l.t('noData'),
                style: const TextStyle(color: AppTheme.textSecondary))),
      );

  PieChartSectionData _pieSection(int count, Color color) =>
      PieChartSectionData(
        value: count.toDouble(),
        color: color,
        title: '$count',
        radius: 35,
        titleStyle: const TextStyle(
            color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
      );

  Widget _legendChip(String label, Color color, int count, int total) {
    final pct = total > 0 ? (count / total * 100).round() : 0;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 12,
          height: 12,
          decoration:
              BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text('$label: $count ($pct%)',
          style:
              const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
    ]);
  }

  Widget _statTile(String label, int value, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(children: [
          Container(
              width: 4,
              height: 32,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$value',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: color)),
                Text(label,
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ]),
      );
}
