import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/paper.dart';

/// "الراتب": one payslip at a time, with a dotted-leader ledger.
class PayslipScreen extends StatefulWidget {
  const PayslipScreen({super.key});

  @override
  State<PayslipScreen> createState() => PayslipScreenState();
}

class PayslipScreenState extends State<PayslipScreen> {
  final _api = ErpNextApiService();
  bool _loading = true;
  bool _loadingSlip = false;
  List<Map<String, dynamic>> _slips = [];
  final Map<String, Map<String, dynamic>> _detail = {};
  int _i = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => reload());
  }

  Future<void> reload() async {
    final eid = context.read<AuthProvider>().employeeId;
    if (eid.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = _slips.isEmpty);
    try {
      final list = await _api.getSalarySlips(eid);
      _slips = list
          .cast<Map>()
          .map(Map<String, dynamic>.from)
          .where((s) => s['status'] != 'Cancelled')
          .toList()
        ..sort((a, b) =>
            '${b['end_date'] ?? b['posting_date']}'.compareTo('${a['end_date'] ?? a['posting_date']}'));
      _detail.clear();
      _i = 0;
    } catch (e) {
      debugPrint('Payslip: $e');
    }
    if (mounted) setState(() => _loading = false);
    await _ensureDetail();
  }

  Future<void> _ensureDetail() async {
    if (_slips.isEmpty) return;
    final name = '${_slips[_i]['name']}';
    if (_detail.containsKey(name)) return;
    setState(() => _loadingSlip = true);
    try {
      _detail[name] = await _api.getSalarySlip(name);
    } catch (e) {
      debugPrint('Payslip detail: $e');
    }
    if (mounted) setState(() => _loadingSlip = false);
  }

  void _go(int i) {
    setState(() => _i = i);
    _ensureDetail();
  }

  DateTime _periodOf(Map<String, dynamic> s) =>
      Fmt.parse(s['start_date']) ?? Fmt.parse(s['posting_date']) ?? DateTime.now();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final currency = context.watch<AuthProvider>().currency;

    return RefreshIndicator(
      onRefresh: reload,
      color: p.print,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            20, MediaQuery.paddingOf(context).top + 12, 20, 24),
        children: [
          PageTitle(l.t('tc.salary'), actions: [
            if (_slips.isNotEmpty)
              MonthSwitcher(
                label: l.monthYear(_periodOf(_slips[_i])),
                prevLabel: l.t('tc.prevMonth'),
                nextLabel: l.t('tc.nextMonth'),
                onPrev: _i < _slips.length - 1 ? () => _go(_i + 1) : null,
                onNext: _i > 0 ? () => _go(_i - 1) : null,
              ),
          ]),
          const SizedBox(height: 12),
          if (_loading)
            const PaperLoading()
          else if (_slips.isEmpty)
            PaperSheet(
                child: PaperEmpty(
                    title: l.t('tc.noSlips'), hint: l.t('tc.noSlipsHint')))
          else ...[
            _slip(l, p, currency),
            if (_slips.length > 1) ...[
              const SizedBox(height: 18),
              SectionTitle(l.t('tc.earlierSlips')),
              for (var i = 0; i < _slips.length; i++)
                if (i != _i)
                  LeaderRow.text(
                    l.monthYear(_periodOf(_slips[i])),
                    value: Fmt.money(_slips[i]['net_pay']),
                    minHeight: 46,
                    onTap: () => _go(i),
                  ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _slip(AppLocalizations l, PaperColors p, String currency) {
    final s = _slips[_i];
    final d = _detail['${s['name']}'];
    final earnings = ((d?['earnings'] as List?) ?? const []).cast<Map>();
    final deductions = ((d?['deductions'] as List?) ?? const []).cast<Map>();
    final cur = d?['currency']?.toString() ?? currency;
    final status = '${s['status'] ?? ''}';

    final (String stampLabel, Color stampInk) = switch (status) {
      'Submitted' => (l.t('tc.sIssued'), p.approve),
      'Withheld' => (l.t('tc.sWithheld'), p.reject),
      _ => (l.t('tc.sDraft'), p.pending),
    };

    Widget amountRow(Map e, {bool minus = false}) => LeaderRow.text(
          '${e['salary_component'] ?? ''}',
          value: minus ? '${Fmt.money(e['amount'])}-' : Fmt.money(e['amount']),
          valueColor: minus ? p.reject : p.ink,
        );

    List<(String, String)> basis(Map<String, dynamic>? d) {
      if (d == null) return const [];
      num n(Object? v) => num.tryParse('${v ?? ''}') ?? 0;
      final paid = n(d['payment_days']), total = n(d['total_working_days']);
      final reg = n(d['custom_total_regular_hours']);
      final ot = n(d['custom_overtime_hours']);
      return [
        if (total > 0)
          (l.t('tc.paidDays'), '${Fmt.num1(paid)} / ${Fmt.num1(total)}'),
        if (reg > 0) (l.t('tc.regularHours'), Fmt.num1(reg)),
        if (ot > 0) (l.t('tc.overtimeHours'), Fmt.num1(ot)),
      ];
    }

    return PaperSheet(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHeader(l.t('tc.payslip'),
            trailing: StampText('${s['name']}', size: 12, color: p.print)),
        if (_loadingSlip && d == null)
          const PaperLoading()
        else ...[
          // What the pay was worked out from: paid days and, when match_hr
          // fills them, regular and overtime hours. Hidden when empty.
          if (basis(d).isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              child: PrintLabel(l.t('tc.slipBasis'), size: 12),
            ),
            for (final b in basis(d)) LeaderRow.text(b.$1, value: b.$2),
            const SizedBox(height: 6),
          ],
          if (earnings.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              child: PrintLabel(l.t('tc.earnings'), size: 12),
            ),
            for (final e in earnings) amountRow(e),
          ],
          if (deductions.isNotEmpty) ...[
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: p.rule))),
              child: PrintLabel(l.t('tc.deductions'), size: 12),
            ),
            for (final e in deductions) amountRow(e, minus: true),
          ],
          const SizedBox(height: 12),
          // Double-ruled total box
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(border: Border.all(color: p.ink, width: 1)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration:
                  BoxDecoration(border: Border.all(color: p.ink, width: 1)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(l.t('tc.net'),
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700, color: p.ink)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: StampText(Fmt.moneyCur(s['net_pay'], cur),
                            size: 28, color: p.stamp),
                      ),
                    ),
                  ]),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Text(
                _period(l, s['start_date'], s['end_date']),
                style: TextStyle(fontSize: 13, color: p.muted),
              ),
            ),
            InkStamp(stampLabel, color: stampInk, tilt: -6, fontSize: 15, border: 2.5),
          ]),
        ],
      ]),
    );
  }
}

/// "1 to 30 November 2026".
String _period(AppLocalizations l, Object? a, Object? b) {
  final da = Fmt.parse(a), db = Fmt.parse(b);
  if (da == null || db == null) return '';
  if (da.month == db.month && da.year == db.year) {
    return l.tf('tc.periodLine', {'a': da.day, 'b': l.dayMonth(db, year: true)});
  }
  return l.tf('tc.periodLine', {'a': l.dayMonth(da), 'b': l.dayMonth(db, year: true)});
}
