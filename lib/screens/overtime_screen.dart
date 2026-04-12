import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

const _shortMonthsEn = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
const _shortMonthsAr = ['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'];

// ─── Helpers ─────────────────────────────────────────────────────────────────
String _fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _displayDate(DateTime d, {bool short = false}) {
  final months = short ? _shortMonthsEn : _shortMonthsEn;
  return '${d.day} ${months[d.month - 1]}${short ? '' : ' ${d.year}'}';
}

// =============================================================================
// OvertimeScreen
// =============================================================================
class OvertimeScreen extends StatefulWidget {
  const OvertimeScreen({super.key});
  @override
  State<OvertimeScreen> createState() => _OvertimeScreenState();
}

class _OvertimeScreenState extends State<OvertimeScreen>
    with SingleTickerProviderStateMixin {
  final _api = ErpNextApiService();
  late TabController _tabs;

  // Date range — default: current month
  late DateTime _fromDate;
  late DateTime _toDate;

  // Trend year
  late int _trendYear;

  // Loading states
  bool _loading = true;
  bool _trendLoading = true;

  // Data
  Map<String, dynamic> _summary = {};
  Map<String, dynamic> _overtime = {};
  List<dynamic> _dailyLog = [];
  List<dynamic> _overtimeSlips = [];
  Map<String, dynamic> _trend = {};

  // Chart touch state
  int _donutTouched = -1;
  int _barTouched = -1;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    final now = DateTime.now();
    _fromDate = DateTime(now.year, now.month, 1);
    _toDate = now;
    _trendYear = now.year;
    _load();
    _loadTrend();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final eid = context.read<AuthProvider>().employeeId;
      final from = _fmtDate(_fromDate);
      final to = _fmtDate(_toDate);
      final results = await Future.wait([
        _api.getAttendanceSummary(eid, fromDate: from, toDate: to),
        _api.getOvertimeSlips(eid, fromDate: from, toDate: to),
      ]);
      final summaryData = results[0] as Map<String, dynamic>;
      _summary = (summaryData['summary'] as Map<String, dynamic>?) ?? {};
      _overtime = (summaryData['overtime'] as Map<String, dynamic>?) ?? {};
      _dailyLog = (summaryData['daily_log'] as List<dynamic>?) ?? [];
      _overtimeSlips = results[1] as List<dynamic>;
    } catch (e) {
      debugPrint('OvertimeScreen: $e');
      if (mounted) AppSnackBar.error(context, e);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadTrend() async {
    setState(() => _trendLoading = true);
    try {
      final eid = context.read<AuthProvider>().employeeId;
      _trend = await _api.getMonthlyOvertimeTrend(eid, year: _trendYear);
    } catch (e) {
      debugPrint('Trend: $e');
    }
    if (mounted) setState(() => _trendLoading = false);
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(DateTime.now().year - 3),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _fromDate, end: _toDate),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppTheme.otPrimary,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: AppTheme.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _fromDate = picked.start;
        _toDate = picked.end;
      });
      _load();
    }
  }

  String get _rangeLabel {
    final f = _displayDate(_fromDate, short: true);
    final t = _displayDate(_toDate);
    if (_fromDate.year == _toDate.year && _fromDate.month == _toDate.month) {
      return '${_fromDate.day} – ${_toDate.day} ${_shortMonthsEn[_toDate.month - 1]} ${_toDate.year}';
    }
    return '$f – $t';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppTheme.otPrimary,
        elevation: 0,
        title: Text(l.t('overtime'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          indicatorSize: TabBarIndicatorSize.label,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          tabs: [
            Tab(text: l.t('otOverview')),
            Tab(text: l.t('otDailyLog')),
            Tab(text: l.t('otTrend')),
          ],
        ),
      ),
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverToBoxAdapter(child: _buildHeaderCard(l)),
        ],
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: AppTheme.otPrimary))
            : TabBarView(
                controller: _tabs,
                children: [
                  _buildOverviewTab(l),
                  _buildDailyLogTab(l),
                  _buildTrendTab(l),
                ],
              ),
      ),
    );
  }

  // ── Header Card ──────────────────────────────────────────────────────────────
  Widget _buildHeaderCard(AppLocalizations l) {
    final otHours = (_overtime['total_overtime_hours'] as num?)?.toDouble() ?? 0;
    final otAmount = (_overtime['total_overtime_amount'] as num?)?.toDouble() ?? 0;
    final present = (_summary['present'] as num?)?.toInt() ?? 0;
    final total = (_summary['total_days'] as num?)?.toInt() ?? 0;
    final attPct = total > 0 ? (present * 100 / total).round() : 0;
    final currency = context.read<AuthProvider>().currency;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.otPrimary, Color(0xFF9F67F5)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // KPI row
        Row(children: [
          _kpiChip(l.t('otHours'), '${otHours.toStringAsFixed(1)}h',
              Icons.more_time_rounded),
          const SizedBox(width: 10),
          _kpiChip(l.t('otAmount'), '$currency ${otAmount.toStringAsFixed(0)}',
              Icons.account_balance_wallet_rounded),
          const SizedBox(width: 10),
          _kpiChip(l.t('otAttendanceRate'), '$attPct%',
              Icons.verified_user_rounded),
        ]),
        const SizedBox(height: 14),
        // Date range picker button
        GestureDetector(
          onTap: _pickDateRange,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white30),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.date_range_rounded, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Text(_rangeLabel,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
              const SizedBox(width: 6),
              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white70, size: 18),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _kpiChip(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(children: [
          Icon(icon, color: Colors.white70, size: 16),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
              overflow: TextOverflow.ellipsis),
          Text(label,
              style: const TextStyle(fontSize: 9, color: Colors.white70),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }

  // ── Overview Tab ──────────────────────────────────────────────────────────────
  Widget _buildOverviewTab(AppLocalizations l) {
    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.otPrimary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        child: Column(children: [
          _AttendanceDonutCard(
              summary: _summary,
              l: l,
              touched: _donutTouched,
              onTouch: (i) => setState(() => _donutTouched = i)),
          const SizedBox(height: 14),
          _HoursBreakdownCard(summary: _summary, l: l),
          const SizedBox(height: 14),
          _OvertimeDetailCard(overtime: _overtime, l: l),
          const SizedBox(height: 14),
          _PunctualityCard(summary: _summary, l: l),
        ]),
      ),
    );
  }

  // ── Daily Log Tab ─────────────────────────────────────────────────────────────
  Widget _buildDailyLogTab(AppLocalizations l) {
    if (_dailyLog.isEmpty) {
      return EmptyState(
          icon: Icons.calendar_today_rounded,
          title: l.t('noRecords'),
          subtitle: l.t('attendanceRecordsHere'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      itemCount: _dailyLog.length,
      itemBuilder: (_, i) => _DayLogTile(day: _dailyLog[i], l: l),
    );
  }

  // ── Trend Tab ─────────────────────────────────────────────────────────────────
  Widget _buildTrendTab(AppLocalizations l) {
    return RefreshIndicator(
      onRefresh: _loadTrend,
      color: AppTheme.otPrimary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _YearSelector(
            year: _trendYear,
            onChanged: (y) {
              setState(() => _trendYear = y);
              _loadTrend();
            },
          ),
          const SizedBox(height: 14),
          _trendLoading
              ? const SizedBox(
                  height: 260,
                  child: Center(child: CircularProgressIndicator(color: AppTheme.otPrimary)))
              : _MonthlyBarChart(
                  trend: _trend,
                  touchedIndex: _barTouched,
                  onTouch: (i) => setState(() => _barTouched = i),
                  l: l,
                ),
          if (_overtimeSlips.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(l.t('otSlips'),
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            const SizedBox(height: 10),
            ..._overtimeSlips.map((s) => _OvertimeSlipTile(slip: s, l: l)),
          ],
        ]),
      ),
    );
  }
}

// =============================================================================
// Year Selector
// =============================================================================
class _YearSelector extends StatelessWidget {
  final int year;
  final ValueChanged<int> onChanged;
  const _YearSelector({required this.year, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      IconButton(
        icon: const Icon(Icons.chevron_left_rounded),
        color: AppTheme.otPrimary,
        onPressed: () => onChanged(year - 1),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.dividerColor),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6)],
        ),
        child: Text('$year',
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
      ),
      IconButton(
        icon: const Icon(Icons.chevron_right_rounded),
        color: year < DateTime.now().year ? AppTheme.otPrimary : AppTheme.textLight,
        onPressed: year < DateTime.now().year ? () => onChanged(year + 1) : null,
      ),
    ]);
  }
}

// =============================================================================
// Attendance Donut Card
// =============================================================================
class _AttendanceDonutCard extends StatelessWidget {
  final Map<String, dynamic> summary;
  final AppLocalizations l;
  final int touched;
  final ValueChanged<int> onTouch;
  const _AttendanceDonutCard(
      {required this.summary, required this.l, required this.touched, required this.onTouch});

  @override
  Widget build(BuildContext context) {
    final present = (summary['present'] as num?)?.toInt() ?? 0;
    final absent = (summary['absent'] as num?)?.toInt() ?? 0;
    final halfDay = (summary['half_day'] as num?)?.toInt() ?? 0;
    final onLeave = (summary['on_leave'] as num?)?.toInt() ?? 0;
    final total = (summary['total_days'] as num?)?.toInt() ?? 0;

    // Build data list (only non-zero entries)
    final data = <_PieEntry>[
      if (present > 0) _PieEntry(l.t('present'), present, AppTheme.success),
      if (absent > 0) _PieEntry(l.t('absent'), absent, AppTheme.error),
      if (halfDay > 0) _PieEntry(l.t('halfDay'), halfDay, AppTheme.warning),
      if (onLeave > 0) _PieEntry(l.t('onLeave'), onLeave, AppTheme.primary),
    ];

    final sections = data.isEmpty
        ? [PieChartSectionData(value: 1, color: AppTheme.dividerColor, radius: 50, showTitle: false)]
        : data.asMap().entries.map((e) {
            final isTouched = touched == e.key;
            final pct = total > 0 ? (e.value.count * 100 / total).round() : 0;
            return PieChartSectionData(
              value: e.value.count.toDouble(),
              color: e.value.color,
              radius: isTouched ? 58 : 50,
              title: isTouched ? '$pct%' : '',
              titleStyle: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
            );
          }).toList();

    final touchedEntry = (touched >= 0 && touched < data.length) ? data[touched] : null;

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _cardTitle(l.t('otAttendanceBreakdown')),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          // Donut
          SizedBox(
            width: 148,
            height: 148,
            child: Stack(alignment: Alignment.center, children: [
              PieChart(PieChartData(
                sections: sections,
                centerSpaceRadius: 46,
                sectionsSpace: 3,
                pieTouchData: PieTouchData(
                  touchCallback: (event, response) {
                    if (event is FlTapUpEvent || event is FlPanUpdateEvent) {
                      onTouch(response?.touchedSection?.touchedSectionIndex ?? -1);
                    }
                  },
                ),
              )),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text(
                  touchedEntry != null ? '${touchedEntry.count}' : '$total',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                ),
                Text(
                  touchedEntry?.label ?? l.t('totalDays'),
                  style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ]),
            ]),
          ),
          const SizedBox(width: 18),
          // Legend with mini bars
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: data.isEmpty
                  ? [Text(l.t('noData'),
                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary))]
                  : data.asMap().entries.map((e) {
                      final pct = total > 0 ? (e.value.count / total).clamp(0.0, 1.0) : 0.0;
                      final isTouched = touched == e.key;
                      return GestureDetector(
                        onTap: () => onTouch(isTouched ? -1 : e.key),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Container(
                                  width: 10, height: 10,
                                  decoration: BoxDecoration(color: e.value.color, shape: BoxShape.circle)),
                              const SizedBox(width: 7),
                              Expanded(child: Text(e.value.label,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: isTouched ? AppTheme.textPrimary : AppTheme.textSecondary,
                                      fontWeight: isTouched ? FontWeight.w700 : FontWeight.w500))),
                              Text('${e.value.count}',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: e.value.color)),
                            ]),
                            const SizedBox(height: 4),
                            LayoutBuilder(builder: (_, box) => Stack(children: [
                              Container(width: box.maxWidth, height: 5,
                                  decoration: BoxDecoration(
                                      color: e.value.color.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(3))),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 700),
                                curve: Curves.easeOut,
                                width: box.maxWidth * pct,
                                height: 5,
                                decoration: BoxDecoration(
                                    color: e.value.color,
                                    borderRadius: BorderRadius.circular(3)),
                              ),
                            ])),
                          ]),
                        ),
                      );
                    }).toList(),
            ),
          ),
        ]),
      ]),
    );
  }
}

class _PieEntry {
  final String label;
  final int count;
  final Color color;
  _PieEntry(this.label, this.count, this.color);
}

// =============================================================================
// Hours Breakdown Card
// =============================================================================
class _HoursBreakdownCard extends StatelessWidget {
  final Map<String, dynamic> summary;
  final AppLocalizations l;
  const _HoursBreakdownCard({required this.summary, required this.l});

  @override
  Widget build(BuildContext context) {
    final working = (summary['total_working_hours'] as num?)?.toDouble() ?? 0;
    final regular = (summary['total_regular_hours'] as num?)?.toDouble() ?? 0;
    final overtime = (summary['total_overtime_hours'] as num?)?.toDouble() ?? 0;
    final expected = (summary['total_expected_hours'] as num?)?.toDouble() ?? 0;
    final maxRef = expected > 0 ? expected : working > 0 ? working : 1.0;

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _cardTitle(l.t('otHoursBreakdown')),
        const SizedBox(height: 16),
        _barRow(l.t('otExpected'), expected, maxRef, AppTheme.dividerColor,
            AppTheme.textSecondary),
        const SizedBox(height: 14),
        _barRow(l.t('otWorking'), working, maxRef, AppTheme.primary, AppTheme.primary),
        const SizedBox(height: 14),
        _barRow(l.t('otRegular'), regular, maxRef, AppTheme.success, AppTheme.success),
        const SizedBox(height: 14),
        _barRow(l.t('otOvertime'), overtime, maxRef, AppTheme.otPrimary, AppTheme.otPrimary),
        const SizedBox(height: 16),
        // Summary chips
        Row(children: [
          _chip(l.t('otExpected'), '${expected.toStringAsFixed(0)}h', AppTheme.textSecondary),
          const SizedBox(width: 8),
          _chip(l.t('otWorking'), '${working.toStringAsFixed(1)}h', AppTheme.primary),
          const SizedBox(width: 8),
          _chip(l.t('otOvertime'), '${overtime.toStringAsFixed(1)}h', AppTheme.otPrimary),
        ]),
      ]),
    );
  }

  Widget _barRow(String label, double value, double max, Color trackColor, Color fillColor) {
    final ratio = max > 0 ? (value / max).clamp(0.0, 1.0) : 0.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(label,
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w500))),
        Text('${value.toStringAsFixed(1)}h',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fillColor)),
      ]),
      const SizedBox(height: 5),
      LayoutBuilder(builder: (_, box) => Stack(children: [
        Container(width: box.maxWidth, height: 8,
            decoration: BoxDecoration(
                color: trackColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4))),
        AnimatedContainer(
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOut,
          width: box.maxWidth * ratio,
          height: 8,
          decoration: BoxDecoration(color: fillColor, borderRadius: BorderRadius.circular(4)),
        ),
      ])),
    ]);
  }

  Widget _chip(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10)),
        child: Column(children: [
          Text(value,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
              overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

// =============================================================================
// Overtime Detail Card (gradient)
// =============================================================================
class _OvertimeDetailCard extends StatelessWidget {
  final Map<String, dynamic> overtime;
  final AppLocalizations l;
  const _OvertimeDetailCard({required this.overtime, required this.l});

  @override
  Widget build(BuildContext context) {
    final rate = (overtime['hourly_rate'] as num?)?.toDouble() ?? 0;
    final hours = (overtime['total_overtime_hours'] as num?)?.toDouble() ?? 0;
    final amount = (overtime['total_overtime_amount'] as num?)?.toDouble() ?? 0;
    final currency = context.read<AuthProvider>().currency;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.otPrimary, Color(0xFF9F67F5)]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: AppTheme.otPrimary.withValues(alpha: 0.28),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.more_time_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Text(l.t('otSummary'),
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
        ]),
        const SizedBox(height: 20),
        IntrinsicHeight(
          child: Row(children: [
            Expanded(child: _stat(l.t('otHours'), '${hours.toStringAsFixed(1)}h',
                Icons.timer_rounded)),
            VerticalDivider(color: Colors.white.withValues(alpha: 0.2), thickness: 1, width: 1),
            Expanded(child: _stat(l.t('otHourlyRate'), '$currency ${rate.toStringAsFixed(2)}',
                Icons.price_change_rounded)),
            VerticalDivider(color: Colors.white.withValues(alpha: 0.2), thickness: 1, width: 1),
            Expanded(child: _stat(l.t('otAmount'), '$currency ${amount.toStringAsFixed(2)}',
                Icons.account_balance_wallet_rounded)),
          ]),
        ),
      ]),
    );
  }

  Widget _stat(String label, String value, IconData icon) {
    return Column(children: [
      Icon(icon, color: Colors.white70, size: 18),
      const SizedBox(height: 6),
      FittedBox(
        child: Text(value,
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white)),
      ),
      const SizedBox(height: 3),
      Text(label,
          style: const TextStyle(fontSize: 10, color: Colors.white60),
          textAlign: TextAlign.center),
    ]);
  }
}

// =============================================================================
// Punctuality Card
// =============================================================================
class _PunctualityCard extends StatelessWidget {
  final Map<String, dynamic> summary;
  final AppLocalizations l;
  const _PunctualityCard({required this.summary, required this.l});

  static String _fmtMin(int minutes) {
    if (minutes == 0) return '0m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h == 0 ? '${m}m' : '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final late = (summary['late_entries'] as num?)?.toInt() ?? 0;
    final early = (summary['early_exits'] as num?)?.toInt() ?? 0;
    final lateMin = (summary['total_late_minutes'] as num?)?.toInt() ?? 0;
    final earlyMin = (summary['total_early_exit_minutes'] as num?)?.toInt() ?? 0;
    final present = (summary['present'] as num?)?.toInt() ?? 0;
    final onTime = (present - late).clamp(0, present);
    final onTimeRate = present > 0 ? onTime / present : 1.0;

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _cardTitle(l.t('otPunctuality')),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _tile(
              Icons.login_rounded, l.t('lateEntry'),
              '$late', _fmtMin(lateMin), AppTheme.warning)),
          const SizedBox(width: 12),
          Expanded(child: _tile(
              Icons.logout_rounded, l.t('earlyExit'),
              '$early', _fmtMin(earlyMin), AppTheme.accentOrange)),
        ]),
        if (present > 0) ...[
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.t('otOnTimeRate'),
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: onTimeRate,
                    backgroundColor: AppTheme.dividerColor,
                    color: AppTheme.success,
                    minHeight: 9,
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 14),
            Text('${(onTimeRate * 100).round()}%',
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.success)),
          ]),
          const SizedBox(height: 4),
          Text('$onTime / $present ${l.t('days')} ${l.t('present').toLowerCase()}',
              style: const TextStyle(fontSize: 11, color: AppTheme.textLight)),
        ],
      ]),
    );
  }

  Widget _tile(IconData icon, String label, String count, String duration, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(count,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        const SizedBox(height: 4),
        Text(duration,
            style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

// =============================================================================
// Day Log Tile
// =============================================================================
class _DayLogTile extends StatelessWidget {
  final dynamic day;
  final AppLocalizations l;
  const _DayLogTile({required this.day, required this.l});

  @override
  Widget build(BuildContext context) {
    final status = day['status']?.toString() ?? '';
    final date = day['date']?.toString() ?? '';
    final inTime = day['in_time']?.toString();
    final outTime = day['out_time']?.toString();
    final working = (day['working_hours'] as num?)?.toDouble() ?? 0;
    final overtime = (day['overtime_hours'] as num?)?.toDouble() ?? 0;
    final lateMin = (day['late_entry_minutes'] as num?)?.toInt() ?? 0;
    final earlyMin = (day['early_exit_minutes'] as num?)?.toInt() ?? 0;
    final shift = day['shift']?.toString();
    final color = AppTheme.getStatusColor(status);
    DateTime? dt;
    try { dt = DateTime.parse(date); } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.dividerColor),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))
          ]),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Date badge
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text(dt != null ? '${dt.day}' : '-',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
              Text(dt != null ? _shortMonthsEn[dt.month - 1] : '',
                  style: TextStyle(fontSize: 9, color: color)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(shift ?? '-',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        overflow: TextOverflow.ellipsis)),
                StatusBadge(
                    status: status, localizedLabel: l.localizeStatus(status), fontSize: 10),
              ]),
              const SizedBox(height: 5),
              // In / Out
              if (inTime != null || outTime != null)
                Row(children: [
                  const Icon(Icons.login_rounded, size: 13, color: AppTheme.success),
                  const SizedBox(width: 3),
                  Text(inTime ?? '-',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  const SizedBox(width: 14),
                  const Icon(Icons.logout_rounded, size: 13, color: AppTheme.accentOrange),
                  const SizedBox(width: 3),
                  Text(outTime ?? '-',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  const Spacer(),
                  if (working > 0)
                    Text('${working.toStringAsFixed(1)}h',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                ]),
              const SizedBox(height: 6),
              // Badges
              Wrap(spacing: 6, runSpacing: 4, children: [
                if (overtime > 0)
                  _badge('+${overtime.toStringAsFixed(1)}h OT',
                      Icons.more_time_rounded, AppTheme.otPrimary),
                if (lateMin > 0)
                  _badge('${lateMin}m ${l.t('late')}',
                      Icons.schedule_rounded, AppTheme.warning),
                if (earlyMin > 0)
                  _badge('${earlyMin}m ${l.t('early')}',
                      Icons.exit_to_app_rounded, AppTheme.accentOrange),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _badge(String text, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
      ]),
    );
  }
}

// =============================================================================
// Monthly Bar Chart — grouped: working + overtime
// =============================================================================
class _MonthlyBarChart extends StatelessWidget {
  final Map<String, dynamic> trend;
  final int touchedIndex;
  final ValueChanged<int> onTouch;
  final AppLocalizations l;
  const _MonthlyBarChart({
    required this.trend,
    required this.touchedIndex,
    required this.onTouch,
    required this.l,
  });

  @override
  Widget build(BuildContext context) {
    final months = (trend['months'] as List<dynamic>?) ?? [];
    if (months.isEmpty) {
      return EmptyState(
          icon: Icons.bar_chart_rounded,
          title: l.t('noData'),
          subtitle: l.t('attendanceRecordsHere'));
    }

    double maxH = 0.01;
    for (final e in months) {
      final h = (e['total_hours'] as num?)?.toDouble() ?? 0;
      if (h > maxH) maxH = h;
    }
    maxH *= 1.35;

    final bars = months.asMap().entries.map((e) {
      final i = e.key;
      final total = (e.value['total_hours'] as num?)?.toDouble() ?? 0;
      final ot = (e.value['overtime_hours'] as num?)?.toDouble() ?? 0;
      final isTouched = touchedIndex == i;
      return BarChartGroupData(
        x: i,
        barsSpace: 3,
        barRods: [
          BarChartRodData(
            toY: total,
            color: isTouched
                ? AppTheme.primary
                : AppTheme.primary.withValues(alpha: 0.55),
            width: isTouched ? 11 : 9,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
          ),
          BarChartRodData(
            toY: ot,
            color: isTouched
                ? AppTheme.otPrimary
                : AppTheme.otPrimary.withValues(alpha: 0.65),
            width: isTouched ? 11 : 9,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
          ),
        ],
      );
    }).toList();

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _cardTitle(l.t('otMonthlyTrend')),
        const SizedBox(height: 4),
        Text(l.t('otHoursPerMonth'),
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        const SizedBox(height: 10),
        // Legend
        Row(children: [
          _legendDot(AppTheme.primary, l.t('otWorking')),
          const SizedBox(width: 16),
          _legendDot(AppTheme.otPrimary, l.t('otOvertime')),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 240,
          child: BarChart(BarChartData(
            barGroups: bars,
            maxY: maxH,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) =>
                  const FlLine(color: AppTheme.dividerColor, strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i >= 12) return const SizedBox.shrink();
                    final abbr = l.isArabic
                        ? _shortMonthsAr[i].substring(0, 3)
                        : _shortMonthsEn[i];
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      child: Text(abbr,
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: touchedIndex == i ? FontWeight.w800 : FontWeight.w400,
                              color: touchedIndex == i
                                  ? AppTheme.otPrimary
                                  : AppTheme.textLight)),
                    );
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 36,
                  getTitlesWidget: (value, meta) {
                    if (value == 0 || value == maxH) return const SizedBox.shrink();
                    return Text('${value.toInt()}h',
                        style: const TextStyle(fontSize: 9, color: AppTheme.textLight));
                  },
                ),
              ),
              topTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 22,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i >= months.length) return const SizedBox.shrink();
                    final h = (months[i]['total_hours'] as num?)?.toDouble() ?? 0;
                    if (h == 0) return const SizedBox.shrink();
                    return Text('${h.toStringAsFixed(0)}h',
                        style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: touchedIndex == i ? AppTheme.otPrimary : AppTheme.textSecondary));
                  },
                ),
              ),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            barTouchData: BarTouchData(
              touchCallback: (event, response) {
                if (event is FlTapUpEvent || event is FlPanUpdateEvent) {
                  onTouch(response?.spot?.touchedBarGroupIndex ?? -1);
                }
              },
              touchTooltipData: BarTouchTooltipData(
                tooltipBgColor: AppTheme.otPrimary,
                tooltipRoundedRadius: 10,
                getTooltipItem: (group, _, rod, rodIndex) {
                  final monthName = l.isArabic
                      ? _shortMonthsAr[group.x]
                      : _shortMonthsEn[group.x];
                  final total = (months[group.x]['total_hours'] as num?)?.toDouble() ?? 0;
                  final ot = (months[group.x]['overtime_hours'] as num?)?.toDouble() ?? 0;
                  return BarTooltipItem(
                    '$monthName\n',
                    const TextStyle(
                        color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                    children: [
                      TextSpan(
                        text: '${total.toStringAsFixed(1)}h working\n',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                      TextSpan(
                        text: '${ot.toStringAsFixed(1)}h overtime',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                  );
                },
              ),
            ),
          )),
        ),
      ]),
    );
  }
}

// =============================================================================
// Overtime Slip Tile
// =============================================================================
class _OvertimeSlipTile extends StatelessWidget {
  final dynamic slip;
  final AppLocalizations l;
  const _OvertimeSlipTile({required this.slip, required this.l});

  @override
  Widget build(BuildContext context) {
    final name = slip['name']?.toString() ?? '';
    final start = slip['start_date']?.toString();
    final end = slip['end_date']?.toString();
    final hours = (slip['total_overtime_duration'] as num?)?.toDouble() ?? 0;
    final amount = (slip['overtime_amount'] as num?)?.toDouble() ?? 0;
    final docstatus = (slip['docstatus'] as num?)?.toInt() ?? 0;
    final statusLabel = docstatus == 1 ? 'Submitted' : docstatus == 0 ? 'Draft' : 'Cancelled';
    final currency = context.read<AuthProvider>().currency;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.dividerColor)),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: AppTheme.otPrimary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.more_time_rounded, color: AppTheme.otPrimary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            const SizedBox(height: 3),
            Text('${DateHelper.formatDate(start)} – ${DateHelper.formatDate(end)}',
                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${hours.toStringAsFixed(1)}h',
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.otPrimary)),
          const SizedBox(height: 3),
          Text('$currency ${amount.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          const SizedBox(height: 4),
          StatusBadge(status: statusLabel, fontSize: 9),
        ]),
      ]),
    );
  }
}

// =============================================================================
// Shared helpers
// =============================================================================
class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.dividerColor),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: child,
    );
  }
}

Widget _cardTitle(String text) => Text(text,
    style: const TextStyle(
        fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary));

Widget _legendDot(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
  Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
  const SizedBox(width: 5),
  Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
]);
