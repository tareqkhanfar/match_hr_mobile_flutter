import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/paper.dart';

/// Shift assignments. Today's shift is printed on its own sheet with stamped
/// start and end times; the schedule below is a ruled table.
class ShiftScreen extends StatefulWidget {
  const ShiftScreen({super.key});
  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> {
  final _api = ErpNextApiService();
  bool _loading = true;
  List<dynamic> _shifts = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      _shifts = await _api.getShifts(context.read<AuthProvider>().employeeId);
    } catch (e) {
      debugPrint('Shifts: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  /// The shift where today falls between start_date and end_date (an open
  /// end date counts as ongoing).
  Map<String, dynamic>? get _current {
    final today = Fmt.ymd(DateTime.now());
    for (final s in _shifts) {
      final start = s['start_date']?.toString() ?? '';
      final end = s['end_date']?.toString() ?? '';
      if (start.isEmpty || today.compareTo(start) < 0) continue;
      if (end.isEmpty || today.compareTo(end) <= 0) {
        return Map<String, dynamic>.from(s);
      }
    }
    return null;
  }

  static String _hm(Object? t) {
    final s = t?.toString() ?? '';
    final parts = s.split(':');
    if (parts.length < 2) return '--:--';
    return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
  }

  String _dates(AppLocalizations l, Map s) {
    final a = Fmt.parse(s['start_date']);
    final b = Fmt.parse(s['end_date']);
    if (a == null) return '';
    if (b == null) return l.tf('tc.sinceDate', {'d': l.dayMonth(a, year: true)});
    return l.tf('tc.range',
        {'a': l.dayMonth(a, year: a.year != b.year), 'b': l.dayMonth(b, year: true)});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final current = _current;

    return Scaffold(
      appBar: AppBar(title: Text(l.t('shifts'))),
      body: RefreshIndicator(
        onRefresh: _load,
        color: p.print,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            if (_loading)
              const PaperLoading()
            else if (_shifts.isEmpty)
              PaperSheet(
                  child: PaperEmpty(
                      title: l.t('noShifts'), hint: l.t('shiftsWillAppear')))
            else ...[
              if (current != null) ...[
                PaperSheet(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SheetHeader(current['shift_type'] ?? l.t('currentShift'),
                            trailing: PrintLabel(l.t('tc.today'))),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                              child: _time(p, l.t('startTime'),
                                  _hm(current['start_time']))),
                          Expanded(
                              child: _time(
                                  p, l.t('endTime'), _hm(current['end_time']))),
                        ]),
                        const SizedBox(height: 10),
                        MetaText(_dates(l, current)),
                      ]),
                ),
                const SizedBox(height: 22),
              ],
              SectionTitle(l.t('shiftSchedule')),
              const SizedBox(height: 8),
              PaperSheet(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (var i = 0; i < _shifts.length; i++)
                    _row(l, p, Map<String, dynamic>.from(_shifts[i]),
                        current: current != null &&
                            _shifts[i]['name'] == current['name'],
                        last: i == _shifts.length - 1),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _time(PaperColors p, String label, String t) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PrintLabel(label, size: 12),
        StampText(t, size: 26, color: p.stamp),
      ]);

  Widget _row(AppLocalizations l, PaperColors p, Map<String, dynamic> s,
      {required bool current, required bool last}) {
    return Container(
      color: current ? p.highlight : null,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: RuledRow(
        last: last,
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s['shift_type'] ?? l.t('shiftType'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: p.ink)),
              MetaText(_dates(l, s)),
            ]),
          ),
          const SizedBox(width: 10),
          StampText('${_hm(s['start_time'])}–${_hm(s['end_time'])}',
              size: 15, color: p.stamp),
        ]),
      ),
    );
  }
}
