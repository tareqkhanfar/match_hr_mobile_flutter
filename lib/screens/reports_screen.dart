import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/paper.dart';

enum _Tab { attendance, leave, money }

/// My records: a six-month attendance ledger, the leave balance ledger and a
/// money sheet (net pay tally and expense totals). Printed tables, no charts.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _MonthTally {
  int present = 0, half = 0, leave = 0, absent = 0, late = 0;
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _api = ErpNextApiService();
  _Tab _tab = _Tab.attendance;
  bool _loading = true;

  final Map<String, _MonthTally> _months = {}; // "2026-12" → tally
  Map<String, dynamic> _leave = {};
  List<Map<String, dynamic>> _slips = [];
  List<Map<String, dynamic>> _claims = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final eid = context.read<AuthProvider>().employeeId;
    if (eid.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final now = DateTime.now();
    final start = DateTime(now.year, now.month - 5, 1);
    try {
      final r = await Future.wait<dynamic>([
        _api.getList('Attendance',
            fields: ['status', 'attendance_date', 'late_entry'],
            filters: [
              ['employee', '=', eid],
              ['docstatus', '=', 1],
              ['attendance_date', '>=', Fmt.ymd(start)],
            ],
            limitPageLength: 250).catchError((_) => <dynamic>[]),
        _api.getLeaveBalanceMap(eid).catchError((_) => <String, dynamic>{}),
        _api.getSalarySlips(eid, limit: 6).catchError((_) => <dynamic>[]),
        _api.getExpenseClaims(eid, limit: 50).catchError((_) => <dynamic>[]),
      ]);

      _months.clear();
      for (var i = 5; i >= 0; i--) {
        _months[Fmt.ym(DateTime(now.year, now.month - i))] = _MonthTally();
      }
      for (final a in (r[0] as List)) {
        final d = Fmt.parse(a['attendance_date']);
        final t = d == null ? null : _months[Fmt.ym(d)];
        if (t == null) continue;
        switch (a['status']) {
          case 'Present':
          case 'Work From Home':
            t.present++;
          case 'Half Day':
            t.half++;
          case 'On Leave':
            t.leave++;
          case 'Absent':
            t.absent++;
        }
        if (a['late_entry'] == 1 || a['late_entry'] == true) t.late++;
      }
      _leave = Map<String, dynamic>.from(r[1] as Map);
      _slips = [
        for (final s in (r[2] as List)) Map<String, dynamic>.from(s as Map)
      ].reversed.toList();
      _claims = [
        for (final c in (r[3] as List)) Map<String, dynamic>.from(c as Map)
      ];
    } catch (e) {
      debugPrint('Reports: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  static double _n(Object? v) => num.tryParse('${v ?? 0}')?.toDouble() ?? 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('tc.reports'))),
      body: RefreshIndicator(
        onRefresh: _load,
        color: p.print,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 0, 16, MediaQuery.paddingOf(context).bottom + 24),
          children: [
            FilterTabs<_Tab>(
              tabs: [
                (_Tab.attendance, l.t('tc.rAttendance')),
                (_Tab.leave, l.t('tc.rLeave')),
                (_Tab.money, l.t('tc.rMoney')),
              ],
              selected: _tab,
              onSelect: (t) => setState(() => _tab = t),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const PaperLoading()
            else
              switch (_tab) {
                _Tab.attendance => _attendance(l, p),
                _Tab.leave => _leaveSheet(l, p),
                _Tab.money => _money(l, p),
              },
          ],
        ),
      ),
    );
  }

  // ── Attendance ledger ────────────────────────────────────────────────────
  static const _flex = [13, 8, 8, 9, 8, 8];

  Widget _attendance(AppLocalizations l, PaperColors p) {
    final heads = [
      l.t('tc.month'),
      l.t('tc.present'),
      l.t('tc.late'),
      l.t('tc.sHalfDay'),
      l.t('tc.leave'),
      l.t('tc.absent'),
    ];
    final entries = _months.entries.toList().reversed.toList();
    final empty = entries.every((e) =>
        e.value.present + e.value.half + e.value.leave + e.value.absent == 0);
    return PaperSheet(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHeader(l.t('tc.rAttendanceSheet')),
        if (empty)
          PaperEmpty(title: l.t('tc.rNoAttendance'))
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              for (var i = 0; i < heads.length; i++)
                Expanded(
                  flex: _flex[i],
                  child: Text(heads[i],
                      maxLines: 2,
                      textAlign: i == 0 ? TextAlign.start : TextAlign.center,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.print)),
                ),
            ]),
          ),
          for (var i = 0; i < entries.length; i++)
            _ledgerRow(l, p, entries[i].key, entries[i].value,
                last: i == entries.length - 1),
        ],
      ]),
    );
  }

  Widget _ledgerRow(AppLocalizations l, PaperColors p, String ym, _MonthTally t,
      {required bool last}) {
    final d = DateTime.parse('$ym-01');
    Widget cell(int flex, int n, Color ink) => Expanded(
        flex: flex,
        child: Center(
            child: n == 0
                ? Text('—', style: TextStyle(color: p.faint))
                : StampText('$n', size: 15, color: ink)));
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: p.rule))),
      child: Row(children: [
        Expanded(
          flex: _flex[0],
          child: Text(
              d.year == DateTime.now().year
                  ? l.monthName(d.month)
                  : l.monthYear(d),
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600, color: p.ink)),
        ),
        cell(_flex[1], t.present, p.stamp),
        cell(_flex[2], t.late, p.pending),
        cell(_flex[3], t.half, p.stamp),
        cell(_flex[4], t.leave, p.stamp),
        cell(_flex[5], t.absent, p.reject),
      ]),
    );
  }

  // ── Leave ledger ─────────────────────────────────────────────────────────
  Widget _leaveSheet(AppLocalizations l, PaperColors p) {
    final types = _leave.entries
        .where((e) => e.value is Map)
        .map((e) => (e.key, Map<String, dynamic>.from(e.value as Map)))
        .toList();
    return PaperSheet(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHeader(l.t('tc.rLeaveSheet')),
        if (types.isEmpty)
          PaperEmpty(title: l.t('tc.noLeaveTypes'))
        else
          for (var i = 0; i < types.length; i++)
            _leaveRow(l, p, types[i].$1, types[i].$2,
                last: i == types.length - 1),
      ]),
    );
  }

  Widget _leaveRow(AppLocalizations l, PaperColors p, String type,
      Map<String, dynamic> m,
      {required bool last}) {
    final alloc = _n(m['allocated_leaves']);
    final left = _n(m['balance_leaves']);
    final used = (alloc - left).clamp(0, double.infinity).toDouble();
    return RuledRow(
      last: last,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(l.leaveTypeLabels[type] ?? type,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: p.ink)),
          ),
          Text('${l.t('tc.left')} ', style: TextStyle(fontSize: 13, color: p.muted)),
          StampText(Fmt.num1(left), size: 18, color: left > 0 ? p.stamp : p.reject),
        ]),
        if (alloc > 0) ...[
          const SizedBox(height: 6),
          // Used share of the allocation, as an ink bar on a ruled track.
          Container(
            height: 8,
            color: p.offDay,
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: (used / alloc).clamp(0.0, 1.0),
              child: Container(color: p.stamp.withValues(alpha: .8)),
            ),
          ),
          const SizedBox(height: 4),
          MetaText(l.tf('tc.usedOf',
              {'u': Fmt.num1(used), 'a': Fmt.num1(alloc)})),
        ],
      ]),
    );
  }

  // ── Money ────────────────────────────────────────────────────────────────
  Widget _money(AppLocalizations l, PaperColors p) {
    final cur = context.read<AuthProvider>().currency;
    final year = DateTime.now().year;
    double claimed = 0, paid = 0, waiting = 0;
    for (final c in _claims) {
      final d = Fmt.parse(c['posting_date']);
      if (d == null || d.year != year) continue;
      final amt = _n(c['total_claimed_amount']);
      claimed += amt;
      if (c['status'] == 'Paid') {
        paid += _n(c['total_sanctioned_amount']) > 0
            ? _n(c['total_sanctioned_amount'])
            : amt;
      } else if (c['approval_status'] != 'Rejected' &&
          c['status'] != 'Cancelled' &&
          c['status'] != 'Rejected') {
        waiting += amt;
      }
    }
    var max = 0.0;
    for (final s in _slips) {
      if (_n(s['net_pay']) > max) max = _n(s['net_pay']);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PaperSheet(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetHeader(l.t('tc.rNetPay')),
          if (_slips.isEmpty)
            PaperEmpty(title: l.t('tc.noSlips'))
          else
            for (var i = 0; i < _slips.length; i++)
              _payRow(l, p, _slips[i], max, cur, last: i == _slips.length - 1),
        ]),
      ),
      const SizedBox(height: 14),
      PaperSheet(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetHeader(l.tf('tc.rExpensesYear', {'y': '$year'})),
          const SizedBox(height: 8),
          LeaderRow.text(l.t('tc.rClaimed'), value: Fmt.moneyCur(claimed, cur)),
          LeaderRow.text(l.t('tc.rPaidBack'),
              value: Fmt.moneyCur(paid, cur), valueColor: p.approve),
          LeaderRow.text(l.t('tc.rWaiting'),
              value: Fmt.moneyCur(waiting, cur),
              valueColor: waiting > 0 ? p.pending : null),
        ]),
      ),
    ]);
  }

  Widget _payRow(AppLocalizations l, PaperColors p, Map<String, dynamic> s,
      double max, String cur,
      {required bool last}) {
    final d = Fmt.parse(s['start_date']) ?? Fmt.parse(s['posting_date']);
    final net = _n(s['net_pay']);
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: p.rule))),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        SizedBox(
          width: 70,
          child: Text(d == null ? '' : l.monthName(d.month),
              style: TextStyle(fontSize: 14, color: p.muted)),
        ),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: max == 0 ? 0 : (net / max).clamp(0.0, 1.0),
              child: Container(height: 10, color: p.approve.withValues(alpha: .8)),
            ),
          ),
        ),
        const SizedBox(width: 8),
        StampText(Fmt.moneyCur(net, cur), size: 14, color: p.ink),
      ]),
    );
  }
}
