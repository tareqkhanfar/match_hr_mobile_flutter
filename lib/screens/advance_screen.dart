import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../services/requests_feed.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/paper.dart';
import '../widgets/request_row.dart';

/// Salary advances: what is still owed at the top, then every advance as a
/// ruled row with its stamp. Tapping one opens its slip.
class AdvanceScreen extends StatefulWidget {
  const AdvanceScreen({super.key});
  @override
  State<AdvanceScreen> createState() => _AdvanceScreenState();
}

class _AdvanceScreenState extends State<AdvanceScreen> {
  final _api = ErpNextApiService();
  bool _loading = true;
  List<Map<String, dynamic>> _advances = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final r = await _api
          .getEmployeeAdvances(context.read<AuthProvider>().employeeId);
      _advances = [for (final m in r) Map<String, dynamic>.from(m as Map)];
    } catch (e) {
      debugPrint('Advances: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  static double _n(Object? v) => num.tryParse('${v ?? 0}')?.toDouble() ?? 0;

  /// Paid out but not yet claimed or returned.
  double get _outstanding {
    var sum = 0.0;
    for (final a in _advances) {
      if (const ['Cancelled', 'Draft'].contains(a['status'])) continue;
      final left =
          _n(a['paid_amount']) - _n(a['claimed_amount']) - _n(a['return_amount']);
      if (left > 0) sum += left;
    }
    return sum;
  }

  void _showDetail(RequestItem item) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final cur = context.read<AuthProvider>().currency;
    final a = item.raw;
    final date = Fmt.parse(a['posting_date']);
    final purpose = (a['purpose'] ?? '').toString().trim();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, MediaQuery.paddingOf(ctx).bottom + 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetHeader(l.t('tc.tAdvance'),
              size: 19,
              trailing: StampText(item.name, size: 13, color: p.muted)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (date != null) MetaText(l.dayMonth(date, year: true)),
                if (purpose.isNotEmpty)
                  Text(purpose,
                      style: TextStyle(fontSize: 16, height: 1.4, color: p.ink)),
              ]),
            ),
            const SizedBox(width: 10),
            if (item.pending)
              SignatureLine(
                  name: item.signer!, caption: l.t('tc.awaitingSignature'))
            else if (item.stampLabel != null)
              InkStamp(item.stampLabel!,
                  color: stampToneColor(p, item.tone),
                  tilt: inkTilt(item.name, max: 4)),
          ]),
          const SizedBox(height: 16),
          LeaderRow.text(l.t('advanceAmount'),
              value: Fmt.moneyCur(a['advance_amount'], cur), valueColor: p.stamp),
          LeaderRow.text(l.t('paidAmount'),
              value: Fmt.moneyCur(a['paid_amount'], cur)),
          LeaderRow.text(l.t('claimedAmount'),
              value: Fmt.moneyCur(a['claimed_amount'], cur)),
          LeaderRow.text(l.t('returnAmount'),
              value: Fmt.moneyCur(a['return_amount'], cur)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final cur = context.watch<AuthProvider>().currency;
    final items = [for (final a in _advances) RequestsFeed.advanceItem(a, l, cur)];
    final owed = _outstanding;

    return Scaffold(
      appBar: AppBar(title: Text(l.t('advances'))),
      body: RefreshIndicator(
        onRefresh: _load,
        color: p.print,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            if (_loading)
              const PaperLoading()
            else if (items.isEmpty)
              PaperSheet(
                  child: PaperEmpty(
                      title: l.t('noAdvances'), hint: l.t('advancesWillAppear')))
            else ...[
              if (owed > 0) ...[
                PaperSheet(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PrintLabel(l.t('tc.stillOwed')),
                            MetaText(l.t('tc.stillOwedHint')),
                          ]),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: StampText(Fmt.moneyCur(owed, cur),
                            size: 24, color: p.stamp),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
              ],
              PaperSheet(
                child: Column(children: [
                  for (var i = 0; i < items.length; i++)
                    RequestRow(
                      item: items[i],
                      showKind: false,
                      last: i == items.length - 1,
                      onTap: () => _showDetail(items[i]),
                    ),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
