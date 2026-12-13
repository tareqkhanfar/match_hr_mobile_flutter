import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../services/requests_feed.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paper.dart';
import '../widgets/request_row.dart';

enum _View { month, year, slips }

/// Overtime as a printed monthly sheet: the month's totals with dotted
/// leaders, a ruled day table, a year tally of ink bars, and the approved
/// overtime slips.
class OvertimeScreen extends StatefulWidget {
  const OvertimeScreen({super.key});
  @override
  State<OvertimeScreen> createState() => _OvertimeScreenState();
}

class _OvertimeScreenState extends State<OvertimeScreen> {
  final _api = ErpNextApiService();
  _View _view = _View.month;

  late DateTime _month;
  late int _year;

  bool _loading = true;
  bool _yearLoading = true;
  Map<String, dynamic> _summary = {};
  Map<String, dynamic> _overtime = {};
  List<Map<String, dynamic>> _days = [];
  List<Map<String, dynamic>> _slips = [];
  List<Map<String, dynamic>> _trend = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _year = now.year;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      _loadYear();
    });
  }

  String get _eid => context.read<AuthProvider>().employeeId;

  Future<void> _load() async {
    setState(() => _loading = true);
    final now = DateTime.now();
    final from = _month;
    final lastDay = DateTime(_month.year, _month.month + 1, 0);
    final to = lastDay.isAfter(now) ? DateTime(now.year, now.month, now.day) : lastDay;
    try {
      final r = await Future.wait<dynamic>([
        _api.getAttendanceSummary(_eid,
            fromDate: Fmt.ymd(from), toDate: Fmt.ymd(to)),
        _api.getOvertimeSlips(_eid),
      ]);
      final s = r[0] as Map<String, dynamic>;
      _summary = Map<String, dynamic>.from(s['summary'] ?? {});
      _overtime = Map<String, dynamic>.from(s['overtime'] ?? {});
      _days = [
        for (final d in (s['daily_log'] as List? ?? []))
          Map<String, dynamic>.from(d as Map)
      ].reversed.toList();
      _slips = [
        for (final m in (r[1] as List)) Map<String, dynamic>.from(m as Map)
      ];
    } catch (e) {
      debugPrint('OvertimeScreen: $e');
      if (mounted) AppSnackBar.error(context, e);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadYear() async {
    setState(() => _yearLoading = true);
    try {
      final t = await _api.getMonthlyOvertimeTrend(_eid, year: _year);
      _trend = [
        for (final m in (t['months'] as List? ?? []))
          Map<String, dynamic>.from(m as Map)
      ];
    } catch (e) {
      debugPrint('Trend: $e');
    }
    if (mounted) setState(() => _yearLoading = false);
  }

  static double _n(Object? v) => num.tryParse('${v ?? 0}')?.toDouble() ?? 0;
  static int _i(Object? v) => _n(v).round();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l.t('tc.overtimeLink'))),
      body: RefreshIndicator(
        color: p.print,
        onRefresh: () => _view == _View.year ? _loadYear() : _load(),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 0, 16, MediaQuery.paddingOf(context).bottom + 24),
          children: [
            FilterTabs<_View>(
              tabs: [
                (_View.month, l.t('tc.otMonth')),
                (_View.year, l.t('tc.otYear')),
                (_View.slips, l.t('tc.otSlips')),
              ],
              selected: _view,
              onSelect: (v) => setState(() => _view = v),
            ),
            const SizedBox(height: 14),
            ...switch (_view) {
              _View.month => _monthView(l, p),
              _View.year => _yearView(l, p),
              _View.slips => _slipsView(l, p),
            },
          ],
        ),
      ),
    );
  }

  // ── Month ────────────────────────────────────────────────────────────────
  List<Widget> _monthView(AppLocalizations l, PaperColors p) {
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;
    final cur = context.read<AuthProvider>().currency;
    final otHours = _n(_overtime['total_overtime_hours']);
    final rate = _n(_overtime['hourly_rate']);
    final amount = _n(_overtime['total_overtime_amount']);

    return [
      Center(
        child: MonthSwitcher(
          label: l.monthYear(_month),
          prevLabel: l.t('tc.prevMonth'),
          nextLabel: l.t('tc.nextMonth'),
          onPrev: () {
            setState(() => _month = DateTime(_month.year, _month.month - 1));
            _load();
          },
          onNext: isCurrent
              ? null
              : () {
                  setState(() => _month = DateTime(_month.year, _month.month + 1));
                  _load();
                },
        ),
      ),
      const SizedBox(height: 14),
      if (_loading)
        const PaperLoading()
      else ...[
        PaperSheet(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SheetHeader(l.t('tc.otSheet')),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  PrintLabel(l.t('tc.otHours'), size: 12),
                  StampText(Fmt.hours(otHours, zeroEmpty: false),
                      size: 30, color: p.stamp),
                ]),
              ),
              if (amount > 0)
                Flexible(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    PrintLabel(l.t('tc.otAmount'), size: 12),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: StampText(Fmt.moneyCur(amount, cur),
                          size: 22, color: p.approve),
                    ),
                  ]),
                ),
            ]),
            if (rate > 0) ...[
              const SizedBox(height: 4),
              MetaText(l.tf('tc.otRate', {'r': Fmt.moneyCur(rate, cur)})),
            ],
            const SizedBox(height: 14),
            LeaderRow.text(l.t('tc.otExpected'),
                value: Fmt.hours(_summary['total_expected_hours'], zeroEmpty: false)),
            LeaderRow.text(l.t('tc.otWorked'),
                value: Fmt.hours(_summary['total_working_hours'], zeroEmpty: false)),
            LeaderRow.text(l.t('tc.otRegular'),
                value: Fmt.hours(_summary['total_regular_hours'], zeroEmpty: false)),
            LeaderRow.text(l.t('tc.otExtra'),
                value: Fmt.hours(_summary['total_overtime_hours'], zeroEmpty: false),
                valueColor: p.stamp),
            const SizedBox(height: 14),
            PrintLabel(l.t('tc.otPunctuality')),
            const SizedBox(height: 2),
            LeaderRow.text(
                l.tf('tc.lateEntriesN', {'n': '${_i(_summary['late_entries'])}'}),
                value: Fmt.hours(_i(_summary['total_late_minutes']) / 60,
                    zeroEmpty: false),
                valueColor:
                    _i(_summary['late_entries']) > 0 ? p.pending : null),
            LeaderRow.text(
                l.tf('tc.earlyExitsN', {'n': '${_i(_summary['early_exits'])}'}),
                value: Fmt.hours(_i(_summary['total_early_exit_minutes']) / 60,
                    zeroEmpty: false),
                valueColor:
                    _i(_summary['early_exits']) > 0 ? p.pending : null),
            const SizedBox(height: 14),
            Row(children: [
              _count(p, l.t('tc.present'), _i(_summary['present']), p.ink),
              _count(p, l.t('tc.sHalfDay'), _i(_summary['half_day']), p.ink),
              _count(p, l.t('tc.leave'), _i(_summary['on_leave']), p.ink),
              _count(p, l.t('tc.absent'), _i(_summary['absent']),
                  _i(_summary['absent']) > 0 ? p.reject : p.ink),
            ]),
          ]),
        ),
        const SizedBox(height: 22),
        SectionTitle(l.t('tc.otDays')),
        const SizedBox(height: 8),
        PaperSheet(
          child: _days.isEmpty
              ? PaperEmpty(title: l.t('tc.otNoDays'))
              : Column(children: [
                  _dayHead(l, p),
                  for (var i = 0; i < _days.length; i++)
                    _dayRow(l, p, _days[i], last: i == _days.length - 1),
                ]),
        ),
      ],
    ];
  }

  Widget _count(PaperColors p, String label, int n, Color ink) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          StampText('$n', size: 20, color: ink),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: p.muted)),
        ]),
      );

  static const _flex = [12, 9, 9, 9, 8];

  Widget _dayHead(AppLocalizations l, PaperColors p) {
    final heads = [
      l.t('tc.colDay'),
      l.t('tc.colIn'),
      l.t('tc.colOut'),
      l.t('tc.colHours'),
      l.t('tc.colExtra'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.print, width: 1.5))),
      child: Row(children: [
        for (var i = 0; i < heads.length; i++)
          Expanded(flex: _flex[i], child: PrintLabel(heads[i], size: 12)),
      ]),
    );
  }

  Widget _dayRow(AppLocalizations l, PaperColors p, Map<String, dynamic> d,
      {required bool last}) {
    final date = Fmt.parse(d['date']);
    final status = (d['status'] ?? '').toString();
    final late = _i(d['late_entry_minutes']);
    final early = _i(d['early_exit_minutes']);
    final ot = _n(d['overtime_hours']);
    final worked = status == 'Present' || status == 'Half Day';
    String t(Object? v) {
      final s = v?.toString() ?? '';
      return s.length >= 5 ? s.substring(0, 5) : (s.isEmpty ? '--:--' : s);
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: p.rule))),
      child: Row(children: [
        Expanded(
          flex: _flex[0],
          child: Text(
              date == null
                  ? ''
                  : '${l.weekdayShort(date.weekday)} ${date.day}',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600, color: p.ink)),
        ),
        if (!worked)
          Expanded(
            flex: _flex[1] + _flex[2] + _flex[3] + _flex[4],
            child: Text(l.localizeStatus(status),
                style: TextStyle(
                    fontSize: 14,
                    color: status == 'Absent' ? p.reject : p.muted)),
          )
        else ...[
          Expanded(
              flex: _flex[1],
              child: StampText(t(d['in_time']),
                  size: 14, color: late > 0 ? p.pending : p.stamp)),
          Expanded(
              flex: _flex[2],
              child: StampText(t(d['out_time']),
                  size: 14, color: early > 0 ? p.pending : p.stamp)),
          Expanded(
              flex: _flex[3],
              child: StampText(Fmt.hours(d['working_hours'], zeroEmpty: false),
                  size: 14, color: p.ink)),
          Expanded(
              flex: _flex[4],
              child: ot > 0
                  ? StampText('+${Fmt.hours(ot)}', size: 14, color: p.approve)
                  : Text('—', style: TextStyle(color: p.faint))),
        ],
      ]),
    );
  }

  // ── Year ─────────────────────────────────────────────────────────────────
  List<Widget> _yearView(AppLocalizations l, PaperColors p) {
    final now = DateTime.now();
    double max = 0;
    double total = 0;
    for (final m in _trend) {
      final h = _n(m['total_hours']);
      total += h;
      if (h > max) max = h;
    }
    return [
      Center(
        child: MonthSwitcher(
          label: '$_year',
          prevLabel: l.t('tc.prevYear'),
          nextLabel: l.t('tc.nextYear'),
          onPrev: () {
            setState(() => _year--);
            _loadYear();
          },
          onNext: _year >= now.year
              ? null
              : () {
                  setState(() => _year++);
                  _loadYear();
                },
        ),
      ),
      const SizedBox(height: 14),
      if (_yearLoading)
        const PaperLoading()
      else
        PaperSheet(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SheetHeader(l.t('tc.otYearSheet'),
                trailing: StampText(Fmt.hours(total, zeroEmpty: false),
                    size: 18, color: p.stamp)),
            const SizedBox(height: 4),
            if (total == 0)
              PaperEmpty(title: l.t('tc.otNoYear'))
            else
              for (var i = 0; i < _trend.length; i++)
                _tally(l, p, _trend[i], max,
                    current: _year == now.year && i + 1 == now.month,
                    last: i == _trend.length - 1),
          ]),
        ),
    ];
  }

  Widget _tally(AppLocalizations l, PaperColors p, Map<String, dynamic> m,
      double max,
      {required bool current, required bool last}) {
    final month = _i(m['month']);
    final h = _n(m['total_hours']);
    return Semantics(
      label: '${l.monthName(month)}, ${l.tf('tc.hoursValue', {'h': Fmt.hours(h, zeroEmpty: false)})}',
      excludeSemantics: true,
      child: Container(
        height: 36,
        decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: p.rule))),
        child: Row(children: [
          SizedBox(
            width: 76,
            child: Text(l.monthName(month),
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                    color: current ? p.ink : p.muted)),
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: max == 0 ? 0 : (h / max).clamp(0.0, 1.0),
                child: Container(height: 10, color: p.stamp.withValues(alpha: .85)),
              ),
            ),
          ),
          SizedBox(
            width: 56,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: h > 0
                  ? StampText(Fmt.hours(h), size: 14, color: p.stamp)
                  : Text('—', style: TextStyle(color: p.faint)),
            ),
          ),
        ]),
      ),
    );
  }

  // ── Slips ────────────────────────────────────────────────────────────────
  List<Widget> _slipsView(AppLocalizations l, PaperColors p) {
    if (_loading) return const [PaperLoading()];
    final items = [for (final s in _slips) RequestsFeed.overtimeItem(s, l)];
    return [
      PaperSheet(
        child: items.isEmpty
            ? PaperEmpty(title: l.t('tc.otNoSlips'), hint: l.t('tc.otNoSlipsHint'))
            : Column(children: [
                for (var i = 0; i < items.length; i++)
                  RequestRow(
                      item: items[i],
                      showKind: false,
                      last: i == items.length - 1),
              ]),
      ),
    ];
  }
}
