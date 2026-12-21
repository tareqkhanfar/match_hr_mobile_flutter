import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../services/checkin_service.dart';
import '../services/erpnext_api_service.dart';
import '../services/requests_feed.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/paper.dart';
import 'notifications_screen.dart';
import 'tasks_screen.dart';

/// "البطاقة": this week's rows, the rubber stamp, and what awaits a signature.
class CardScreen extends StatefulWidget {
  final VoidCallback onOpenRequests;
  const CardScreen({super.key, required this.onOpenRequests});

  @override
  State<CardScreen> createState() => CardScreenState();
}

class CardScreenState extends State<CardScreen> {
  final _api = ErpNextApiService();
  Timer? _clock;
  DateTime _now = DateTime.now();

  bool _loading = true;
  bool _failed = false;
  bool _busy = false;
  bool _nfc = false;
  String? _justStamped; // time shown in green for a moment after a stamp

  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic>? _today;
  List<RequestItem> _pending = [];
  int _openTasks = 0;
  int _unread = 0;
  int _toSign = 0; // requests waiting for this user's decision

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    CheckinService.isNfcAvailable().then((v) {
      if (mounted) setState(() => _nfc = v);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => reload());
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> reload() async {
    final auth = context.read<AuthProvider>();
    final settings = context.read<SettingsProvider>();
    final l = AppLocalizations.of(context);
    final eid = auth.employeeId;
    if (eid.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = _rows.isEmpty;
      _failed = false;
    });
    final now = DateTime.now();
    final prev = DateTime(now.year, now.month - 1, 1);
    try {
      final r = await Future.wait<dynamic>([
        _api.getCheckinSummary(eid, month: Fmt.ym(now)),
        now.day < 8
            ? _api
                .getCheckinSummary(eid, month: Fmt.ym(prev))
                .catchError((_) => <String, dynamic>{})
            : Future.value(<String, dynamic>{}),
        settings.isVisible(AppSection.tasks)
            ? _api.getMyTasks(auth.userEmail).catchError((_) => <dynamic>[])
            : Future.value(<dynamic>[]),
        settings.isVisible(AppSection.notifications)
            ? _api.getUnreadNotificationsCount().catchError((_) => 0)
            : Future.value(0),
        RequestsFeed.load(
                employee: eid,
                currency: auth.currency,
                l: l,
                settings: settings)
            .catchError((_) => <RequestItem>[]),
        _api
            .getPendingApprovals()
            .then((m) => (m['count'] as num?)?.toInt() ?? 0)
            .catchError((_) => 0),
      ]);
      final days = <Map<String, dynamic>>[
        ...(((r[1] as Map)['days'] as List?) ?? const []).cast<Map>().map(Map<String, dynamic>.from),
        ...(((r[0] as Map)['days'] as List?) ?? const []).cast<Map>().map(Map<String, dynamic>.from),
      ];
      final todayKey = Fmt.ymd(now);
      _rows = days.length > 7 ? days.sublist(days.length - 7) : days;
      _today = days.where((d) => d['date'] == todayKey).firstOrNull;
      _openTasks = (r[2] as List)
          .where((t) => const ['Open', 'Working', 'Overdue', 'Pending Review']
              .contains(t['status']))
          .length;
      _unread = r[3] as int;
      _toSign = r[5] as int;
      _pending = (r[4] as List<RequestItem>).where((i) => i.pending).take(3).toList();
    } catch (e) {
      debugPrint('Card: $e');
      _failed = true;
    }
    if (mounted) {
      setState(() {
        _loading = false;
        _now = DateTime.now();
      });
    }
  }

  List<Map<String, dynamic>> get _todayStamps {
    final list = ((_today?['checkins'] as List?) ?? const [])
        .cast<Map>()
        .map(Map<String, dynamic>.from)
        .toList();
    list.sort((a, b) => '${a['time']}'.compareTo('${b['time']}'));
    return list;
  }

  Future<void> _stamp({bool nfc = false}) async {
    final stamps = _todayStamps;
    final onClock = stamps.isNotEmpty && stamps.last['log_type'] == 'IN';
    final type = onClock ? 'OUT' : 'IN';
    final last = stamps.isEmpty ? null : Fmt.parse(stamps.last['time']);
    setState(() => _busy = true);
    final ok = nfc
        ? await CheckinService.stampWithNfc(context, type: type, lastStamp: last)
        : await CheckinService.stamp(context, type: type, lastStamp: last);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _justStamped = Fmt.hmOf(DateTime.now());
    });
    if (ok) {
      await reload();
      Future.delayed(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _justStamped = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final auth = context.watch<AuthProvider>();
    final s = context.watch<SettingsProvider>();
    final showAttendance = s.isVisible(AppSection.attendance);

    return RefreshIndicator(
      onRefresh: reload,
      color: p.print,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            20, MediaQuery.paddingOf(context).top + 12, 20, 24),
        children: [
          PageTitle(
            l.t('tc.timeCard'),
            // The id stays on one line: it wraps as a whole, never at its hyphen.
            subtitleWidget: Wrap(children: [
              Text(l.tf('tc.employeeLine', {'name': auth.employeeName, 'id': ''})),
              Text(auth.employeeId, textDirection: TextDirection.ltr),
            ]),
            actions: [
              if (s.isVisible(AppSection.tasks))
                CountBadge(
                  count: _openTasks,
                  child: IconButton(
                    tooltip: l.tf('tc.tasksBadge', {'n': _openTasks}),
                    icon: LineIcon(LineIcons.tasks, size: 23, color: p.ink),
                    onPressed: () => _push(const TasksScreen()),
                  ),
                ),
              if (s.isVisible(AppSection.notifications))
                CountBadge(
                  count: _unread,
                  color: p.reject,
                  child: IconButton(
                    tooltip: l.tf('tc.notifsBadge', {'n': _unread}),
                    icon: LineIcon(LineIcons.bell, size: 23, color: p.ink),
                    onPressed: () => _push(const NotificationsScreen()),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (_loading)
            const PaperLoading()
          else if (_failed)
            PaperSheet(child: PaperEmpty(title: l.t('tc.cardLoadError')))
          else ...[
            if (showAttendance) ...[
              _table(l, p),
              const SizedBox(height: 18),
              _stampBlock(l, p),
              const SizedBox(height: 22),
            ],
            if (_toSign > 0) ...[
              LeaderRow(
                label: Text(l.t('tc.toSign'),
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700, color: p.pending)),
                value: '$_toSign',
                valueColor: p.pending,
                minHeight: 48,
                onTap: widget.onOpenRequests,
              ),
              const SizedBox(height: 18),
            ],
            if (_pending.isNotEmpty) _pendingBlock(l, p),
          ],
        ],
      ),
    );
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) reload();
  }

  // ── Week table ───────────────────────────────────────────────────────────

  static const _flex = [13, 10, 10, 8];

  Widget _table(AppLocalizations l, PaperColors p) {
    final todayKey = Fmt.ymd(_now);
    double total = 0;
    for (final d in _rows) {
      total += num.tryParse('${d['working_hours'] ?? 0}')?.toDouble() ?? 0;
    }
    final stamps = _todayStamps;
    final waiting = stamps.isNotEmpty && stamps.last['log_type'] == 'IN';

    Widget head(String t, int i) => Expanded(
          flex: _flex[i],
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: i == 0 ? 0 : 8),
            child: PrintLabel(t, size: 12),
          ),
        );

    return Semantics(
      container: true,
      label: l.t('tc.timeCard'),
      child: PaperSheet(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: p.print, width: 1.5))),
            child: Row(children: [
              head(l.t('tc.colDay'), 0),
              head(l.t('tc.colIn'), 1),
              head(l.t('tc.colOut'), 2),
              head(l.t('tc.colHours'), 3),
            ]),
          ),
          for (var i = 0; i < _rows.length; i++)
            _row(l, p, _rows[i], i,
                today: _rows[i]['date'] == todayKey,
                waiting: _rows[i]['date'] == todayKey && waiting),
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Row(children: [
              Expanded(
                  child: Text(l.t('tc.weekTotal'),
                      style: TextStyle(fontSize: 13, color: p.muted))),
              Text(
                  l.tf('tc.hoursValue',
                      {'h': Fmt.hours(total, zeroEmpty: false)}),
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: p.ink)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _row(AppLocalizations l, PaperColors p, Map<String, dynamic> d, int i,
      {required bool today, required bool waiting}) {
    final date = Fmt.parse(d['date']) ?? _now;
    final status = '${d['status'] ?? ''}';
    final hasStamps = ((d['checkins'] as List?) ?? const []).isNotEmpty;
    final inT = Fmt.hm(d['first_checkin']);
    final outRaw = d['last_checkout'];
    final outT = outRaw != null && outRaw != d['first_checkin'] ? Fmt.hm(outRaw) : '';
    final dayLabel = today
        ? l.tf('tc.todayN', {'n': date.day})
        : '${l.weekday(date)} ${date.day}';

    BoxDecoration cellLine() => BoxDecoration(
        border: BorderDirectional(start: BorderSide(color: p.rule)));
    Widget cell(int flex, Widget child) => Expanded(
          flex: flex,
          child: Container(
            height: 38,
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsetsDirectional.only(start: 8),
            decoration: cellLine(),
            child: child,
          ),
        );

    Widget? spanStamp;
    if (!hasStamps) {
      if (status == 'On Leave') {
        spanStamp = InkStamp(l.t('tc.sLeave'), color: p.reject, tilt: -3);
      } else if (status == 'Holiday') {
        spanStamp = InkStamp(l.t('tc.sHoliday'), color: p.muted, tilt: 2);
      } else if (status == 'Absent' && !today) {
        spanStamp = InkStamp(l.t('tc.sAbsent'), color: p.faint, tilt: -2);
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: today ? p.highlight : null,
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Row(children: [
        Expanded(
          flex: _flex[0],
          child: Text(dayLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: today ? FontWeight.w700 : FontWeight.w400,
                  color: p.ink)),
        ),
        if (spanStamp != null)
          Expanded(
            flex: _flex[1] + _flex[2],
            child: SizedBox(height: 38, child: Center(child: spanStamp)),
          )
        else ...[
          cell(
              _flex[1],
              inT.isEmpty
                  ? (today ? DashedBox(color: p.faint) : const SizedBox())
                  : StampText(inT, tilt: inkTilt('${d['date']}in', max: 2.5))),
          cell(
              _flex[2],
              waiting || (today && inT.isNotEmpty && outT.isEmpty)
                  ? DashedBox(color: p.faint)
                  : outT.isEmpty
                      ? const SizedBox()
                      : StampText(outT,
                          tilt: inkTilt('${d['date']}out', max: 2.5))),
        ],
        cell(
            _flex[3],
            Text(Fmt.hours(d['working_hours']),
                style: TextStyle(fontSize: 13, color: p.ink))),
      ]),
    );
  }

  // ── Rubber stamp ─────────────────────────────────────────────────────────

  Widget _stampBlock(AppLocalizations l, PaperColors p) {
    final stamps = _todayStamps;
    final last = stamps.isEmpty ? null : stamps.last;
    final onClock = last?['log_type'] == 'IN';
    final firstIn = stamps.where((c) => c['log_type'] == 'IN').firstOrNull;
    final shift = _today?['shift']?.toString();

    final String label;
    final Color ink;
    if (_justStamped != null) {
      label = l.t('tc.stamped');
      ink = p.approve;
    } else {
      label = onClock ? l.t('tc.stampOut') : l.t('tc.stampIn');
      ink = p.print;
    }

    final String title;
    final String note;
    if (onClock) {
      title = l.t('tc.onTheClock');
      final t = Fmt.hm(firstIn?['time'] ?? last?['time']);
      note = shift == null || shift.isEmpty
          ? l.tf('tc.inNote', {'t': t})
          : l.tf('tc.inNoteShift', {'t': t, 'shift': shift});
    } else if (last != null) {
      title = l.tf('tc.outAt', {'t': Fmt.hm(last['time'])});
      note = l.tf('tc.outNote',
          {'h': Fmt.hours(_today?['working_hours'], zeroEmpty: false)});
    } else {
      title = l.t('tc.notIn');
      note = _today?['status'] == 'Holiday'
          ? l.t('tc.dayOffNote')
          : l.t('tc.notInNote');
    }

    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      RubberStampButton(
        label: label,
        time: _justStamped ?? Fmt.hmOf(_now),
        color: ink,
        busy: _busy,
        onPressed: _justStamped != null ? null : () => _stamp(),
      ),
      const SizedBox(width: 18),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w700, color: p.ink)),
          const SizedBox(height: 4),
          Text(note,
              style: TextStyle(fontSize: 13, height: 1.6, color: p.muted)),
          if (_nfc)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.padded),
                onPressed: _busy || _justStamped != null
                    ? null
                    : () => _stamp(nfc: true),
                child: Text(l.t('tc.stampWithNfc')),
              ),
            ),
        ]),
      ),
    ]);
  }

  // ── Awaiting signature ───────────────────────────────────────────────────

  Widget _pendingBlock(AppLocalizations l, PaperColors p) {
    String kind(RequestKind k) => switch (k) {
          RequestKind.leave => l.t('tc.tLeave'),
          RequestKind.expense => l.t('tc.tExpense'),
          RequestKind.advance => l.t('tc.tAdvance'),
          RequestKind.overtime => l.t('tc.tOvertime'),
        };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle(l.t('tc.awaitingSignature')),
      for (final item in _pending)
        InkWell(
          onTap: widget.onOpenRequests,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.only(bottom: 8, top: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Flexible(
                flex: 0,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.55),
                  child: Text(
                      '${kind(item.kind)} ${item.kind == RequestKind.leave ? item.sub : item.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, color: p.ink)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                  child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: DottedLine(color: p.dots),
              )),
              const SizedBox(width: 8),
              Text(item.signer ?? '',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: p.pending)),
            ]),
          ),
        ),
    ]);
  }
}
