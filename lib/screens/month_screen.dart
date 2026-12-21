import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/checkin_service.dart';
import '../services/erpnext_api_service.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/paper.dart';

/// "الشهر": month totals, a ticked calendar, and the stamps of one day.
class MonthScreen extends StatefulWidget {
  const MonthScreen({super.key});

  @override
  State<MonthScreen> createState() => MonthScreenState();
}

class MonthScreenState extends State<MonthScreen> {
  final _api = ErpNextApiService();
  late DateTime _month;
  late DateTime _selected;
  bool _loading = true;
  Map<String, dynamic> _summary = {};
  Map<String, Map<String, dynamic>> _days = {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) => reload());
  }

  Future<void> reload() async {
    final eid = context.read<AuthProvider>().employeeId;
    if (eid.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = _days.isEmpty);
    try {
      final r = await _api.getCheckinSummary(eid, month: Fmt.ym(_month));
      _summary = Map<String, dynamic>.from((r['summary'] as Map?) ?? {});
      _days = {
        for (final d in ((r['days'] as List?) ?? const []).cast<Map>())
          '${d['date']}': Map<String, dynamic>.from(d)
      };
    } catch (e) {
      debugPrint('Month: $e');
      _summary = {};
      _days = {};
    }
    if (mounted) setState(() => _loading = false);
  }

  void _shift(int delta) {
    final now = DateTime.now();
    final m = DateTime(_month.year, _month.month + delta);
    setState(() {
      _month = m;
      _selected = (m.year == now.year && m.month == now.month)
          ? DateTime(now.year, now.month, now.day)
          : DateTime(m.year, m.month, 1);
      _days = {};
    });
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;

    return RefreshIndicator(
      onRefresh: reload,
      color: p.print,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            20, MediaQuery.paddingOf(context).top + 12, 20, 24),
        children: [
          PageTitle(l.t('tc.month'), actions: [
            MonthSwitcher(
              label: l.monthYear(_month),
              prevLabel: l.t('tc.prevMonth'),
              nextLabel: l.t('tc.nextMonth'),
              onPrev: () => _shift(-1),
              onNext: isCurrent ? null : () => _shift(1),
            ),
          ]),
          const SizedBox(height: 12),
          _totals(l, p),
          const SizedBox(height: 12),
          if (_loading) const PaperLoading() else _calendar(l, p, now),
          const SizedBox(height: 14),
          if (!_loading) _dayDetail(l, p, now),
        ],
      ),
    );
  }

  Widget _totals(AppLocalizations l, PaperColors p) {
    Widget cell(String label, Object? v, Color ink, bool first) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: first
                ? null
                : BoxDecoration(
                    border: BorderDirectional(start: BorderSide(color: p.rule))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              PrintLabel(label, size: 12),
              StampText('${v ?? 0}', size: 22, color: ink),
            ]),
          ),
        );
    return PaperSheet(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(children: [
          cell(l.t('tc.present'), _summary['present'], p.stamp, true),
          cell(l.t('tc.late'), _summary['late_entries'], p.pending, false),
          cell(l.t('tc.leave'), _summary['on_leave'], p.reject, false),
          cell(l.t('tc.absent'), _summary['absent'], p.ink, false),
        ]),
      ),
    );
  }

  Widget _calendar(AppLocalizations l, PaperColors p, DateTime now) {
    final first = DateTime(_month.year, _month.month, 1);
    final daysIn = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = (first.weekday + 1) % 7; // Saturday first
    final cells = offset + daysIn;
    final rows = (cells / 7).ceil();
    const order = [6, 7, 1, 2, 3, 4, 5]; // Sat..Fri as DateTime.weekday

    return Semantics(
      container: true,
      label: l.monthYear(_month),
      child: PaperSheet(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: p.print, width: 1.5))),
            child: Row(children: [
              for (final w in order)
                Expanded(
                    child: Center(
                        child: ExcludeSemantics(
                            child: PrintLabel(l.weekdayShort(w), size: 12)))),
            ]),
          ),
          for (var r = 0; r < rows; r++)
            Row(children: [
              for (var c = 0; c < 7; c++)
                Expanded(child: _cell(l, p, now, r * 7 + c - offset + 1, daysIn)),
            ]),
        ]),
      ),
    );
  }

  Widget _cell(AppLocalizations l, PaperColors p, DateTime now, int n, int daysIn) {
    final ruled = BoxDecoration(border: Border(bottom: BorderSide(color: p.rule)));
    if (n < 1 || n > daysIn) return Container(height: 48, decoration: ruled);

    final date = DateTime(_month.year, _month.month, n);
    final d = _days[Fmt.ymd(date)];
    final isToday = Fmt.sameDay(date, now);
    final future = date.isAfter(now) && !isToday;
    final selected = Fmt.sameDay(date, _selected);
    final status = '${d?['status'] ?? ''}';
    final hasStamps = ((d?['checkins'] as List?) ?? const []).isNotEmpty;
    final late = d?['late_entry'] == true;
    final lateMin = (d?['late_minutes'] as num?)?.toInt() ?? 0;

    Widget? mark;
    String state;
    if (hasStamps && late) {
      mark = StampText(l.isArabic ? '+$lateMinد' : '+${lateMin}m',
          size: 12, color: p.pending);
      state = l.tf('tc.lateBy', {'m': lateMin});
    } else if (hasStamps) {
      mark = SizedBox(
          width: 18,
          height: 14,
          child: CustomPaint(painter: _TickMark(p.stamp)));
      state = l.t('tc.present');
    } else if (status == 'On Leave') {
      mark = FittedBox(
        fit: BoxFit.scaleDown,
        child: InkStamp(l.t('tc.sLeave'),
            color: p.reject, tilt: -6, fontSize: 11, border: 1.5, hPad: 3),
      );
      state = l.t('tc.leave');
    } else if (status == 'Absent' && !isToday) {
      mark = Text('—', style: TextStyle(color: p.reject, fontWeight: FontWeight.w700));
      state = l.t('tc.absent');
    } else if (status == 'Holiday') {
      state = l.t('tc.sHoliday');
    } else if (future) {
      state = l.t('tc.upcoming');
    } else {
      state = isToday ? l.t('tc.today') : '';
    }

    final bg = isToday
        ? p.highlight
        : status == 'Holiday'
            ? p.offDay
            : p.sheet;

    return Semantics(
      button: true,
      selected: selected,
      label: l.tf('tc.dayCell', {'d': n, 'm': l.monthName(_month.month), 's': state}),
      child: InkWell(
        onTap: () => setState(() => _selected = date),
        child: Container(
          height: 48,
          padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
          decoration: BoxDecoration(
            color: bg,
            border: selected
                ? Border.all(color: p.ink, width: 2)
                : Border(
                    bottom: BorderSide(color: p.rule),
                    left: BorderSide(color: p.rule.withValues(alpha: .5))),
          ),
          child: ExcludeSemantics(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$n',
                  style: TextStyle(
                      fontSize: 11,
                      height: 1.1,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                      color: future ? p.faint : p.ink)),
              Expanded(child: Center(child: mark ?? const SizedBox())),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _dayDetail(AppLocalizations l, PaperColors p, DateTime now) {
    final d = _days[Fmt.ymd(_selected)];
    final isToday = Fmt.sameDay(_selected, now);
    final future = _selected.isAfter(now) && !isToday;
    final title =
        '${isToday ? l.t('tc.todayPrefix') : ''}${l.weekday(_selected)} ${l.dayMonth(_selected)}';
    final status = '${d?['status'] ?? ''}';
    final stamps = ((d?['checkins'] as List?) ?? const [])
        .cast<Map>()
        .map(Map<String, dynamic>.from)
        .toList()
      ..sort((a, b) => '${a['time']}'.compareTo('${b['time']}'));

    final rows = <Widget>[];
    void add(String kind, String time, String note,
        {Color? ink, double? lat, double? lng}) {
      rows.add(Container(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(children: [
          SizedBox(width: 48, child: PrintLabel(kind, size: 12)),
          if (time.isNotEmpty) ...[
            StampText(time, size: 17, color: ink ?? p.stamp),
            const SizedBox(width: 12),
          ],
          Expanded(
              child: Text(note, style: TextStyle(fontSize: 13, color: p.muted))),
          if (lat != null && lng != null && (lat != 0 || lng != 0))
            TextButton(
              onPressed: () => CheckinService.openMap(context, lat, lng),
              child: Text(l.t('tc.map')),
            ),
        ]),
      ));
    }

    if (stamps.isNotEmpty) {
      final firstInName =
          stamps.where((c) => c['log_type'] == 'IN').firstOrNull?['name'];
      for (final c in stamps) {
        final isIn = c['log_type'] == 'IN';
        final device = '${c['device_id'] ?? ''}';
        var note = device.isEmpty || device == 'mobile_app'
            ? l.t('tc.byPhone')
            : l.t('tc.byDevice');
        Color? ink;
        if (isIn && c['name'] == firstInName && d?['late_entry'] == true) {
          note = l.tf('tc.lateBy', {'m': d?['late_minutes'] ?? 0});
          ink = p.pending;
        }
        add(isIn ? l.t('tc.in') : l.t('tc.out'), Fmt.hm(c['time']), note,
            ink: ink,
            lat: (c['latitude'] as num?)?.toDouble(),
            lng: (c['longitude'] as num?)?.toDouble());
      }
      if (isToday && stamps.last['log_type'] == 'IN') {
        add(l.t('tc.out'), '--:--', l.t('tc.notStampedYet'), ink: p.faint);
      }
      final worked = num.tryParse('${d?['working_hours'] ?? 0}') ?? 0;
      final ot = num.tryParse('${d?['overtime_hours'] ?? 0}') ?? 0;
      if (worked > 0) {
        rows.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            [
              l.tf('tc.worked', {'h': Fmt.hours(worked)}),
              if (ot > 0) l.tf('tc.overtime', {'h': Fmt.hours(ot)}),
            ].join(l.isArabic ? '، ' : ', '),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.ink),
          ),
        ));
      }
    } else if (status == 'On Leave') {
      final lt = '${d?['leave_type'] ?? ''}';
      add(l.t('tc.sLeave'), '', lt.isEmpty ? '' : (l.leaveTypeLabels[lt] ?? lt));
    } else if (status == 'Holiday') {
      add(l.t('tc.sHoliday'), '', '${d?['holiday_name'] ?? l.t('tc.noWork')}');
    } else if (future) {
      add(l.t('tc.upcoming'), '', l.t('tc.noRecord'));
    } else if (status == 'Absent' && !isToday) {
      add(l.t('tc.sAbsent'), '', l.t('tc.noRecord'), ink: p.reject);
    } else {
      add(l.t('tc.in'), '--:--', l.t('tc.notStampedYet'), ink: p.faint);
    }

    final separated = <Widget>[];
    for (var i = 0; i < rows.length; i++) {
      separated.add(rows[i]);
      if (i < rows.length - 1) separated.add(Divider(height: 1, color: p.rule));
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
        header: true,
        child: Text(title,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.ink)),
      ),
      const SizedBox(height: 6),
      PaperSheet(child: Column(children: separated)),
    ]);
  }
}

class _TickMark extends CustomPainter {
  final Color color;
  _TickMark(this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 18;
    canvas.drawPath(
        Path()
          ..moveTo(2 * k, 7.5 * k)
          ..lineTo(6.5 * k, 11.5 * k)
          ..lineTo(16 * k, 2 * k),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_TickMark o) => o.color != color;
}
