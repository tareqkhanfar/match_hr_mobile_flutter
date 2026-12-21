import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/erpnext_api_service.dart';
import '../services/requests_feed.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import 'common_widgets.dart';
import 'paper.dart';

/// A request waiting for the signed-in approver: a leave application or an
/// expense claim, as returned by approval.get_pending_approvals.
class Approval {
  final Map<String, dynamic> raw;
  const Approval(this.raw);

  bool get isLeave => raw['kind'] == 'leave';
  String get doctype => isLeave ? 'Leave Application' : 'Expense Claim';
  String get name => '${raw['name']}';
  String get employeeName => '${raw['employee_name'] ?? raw['employee'] ?? ''}';

  /// "مندوب مبيعات، الخليل"
  String role(AppLocalizations l) => [raw['designation'], raw['branch']]
      .where((v) => v != null && '$v'.trim().isNotEmpty && '$v' != 'null')
      .join(l.isArabic ? '، ' : ', ');

  static List<Approval> fromResponse(Map<String, dynamic> m) => [
        for (final x in (m['leaves'] as List? ?? const []))
          Approval(Map<String, dynamic>.from(x as Map)),
        for (final x in (m['expenses'] as List? ?? const []))
          Approval(Map<String, dynamic>.from(x as Map)),
      ];
}

String _leaveTitle(AppLocalizations l, Map<String, dynamic> m) {
  final type = '${m['leave_type'] ?? ''}';
  final typeLabel = '\u2068${l.leaveTypeLabels[type] ?? type}\u2069';
  return '$typeLabel${l.isArabic ? '، ' : ', '}${RequestsFeed.days(l, m['total_leave_days'])}';
}

/// One row in "بانتظار توقيعك": who asked, for what, and when.
class ApprovalRow extends StatelessWidget {
  final Approval item;
  final String currency;
  final bool last;
  final VoidCallback onTap;
  const ApprovalRow(
      {super.key,
      required this.item,
      required this.currency,
      required this.onTap,
      this.last = false});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final m = item.raw;
    final what = item.isLeave
        ? _leaveTitle(l, m)
        : Fmt.moneyCur(m['total_claimed_amount'], '${m['currency'] ?? currency}');
    final when = item.isLeave
        ? RequestsFeed.range(l, m['from_date'], m['to_date'])
        : l.tf('tc.submittedOn',
            {'d': l.dayMonth(Fmt.parse(m['posting_date']) ?? DateTime.now())});
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: p.rule))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              PrintLabel(item.isLeave ? l.t('tc.tLeave') : l.t('tc.tExpense'), size: 12),
              Text(item.employeeName,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: p.ink)),
              Text('$what\n$when',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: p.muted, height: 1.35)),
            ]),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 84,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(l.t('tc.approve'),
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: p.pending)),
              DottedLine(color: p.dots),
            ]),
          ),
          Icon(Icons.chevron_right, size: 20, color: p.faint),
        ]),
      ),
    );
  }
}

/// Opens the request as a sheet with the facts and the two decisions.
/// Returns true when the request was decided (or found already decided).
Future<bool> showApprovalSheet(BuildContext context, Approval item,
    {required String currency}) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => _ApprovalSheet(item: item, currency: currency),
  );
  return r ?? false;
}

class _ApprovalSheet extends StatefulWidget {
  final Approval item;
  final String currency;
  const _ApprovalSheet({required this.item, required this.currency});

  @override
  State<_ApprovalSheet> createState() => _ApprovalSheetState();
}

class _ApprovalSheetState extends State<_ApprovalSheet> {
  final _api = ErpNextApiService();
  final _reason = TextEditingController();
  bool _rejecting = false;
  String? _busy; // 'approve' | 'reject'
  String? _stamp; // label shown once decided

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _decide(String action) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = action);
    try {
      await _api.decideRequest(
          doctype: widget.item.doctype,
          name: widget.item.name,
          action: action,
          reason: action == 'reject' ? _reason.text : null);
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() {
        _busy = null;
        _stamp = action == 'approve' ? l.t('tc.sApproved') : l.t('tc.sRejected');
      });
      final quick = MediaQuery.of(context).disableAnimations;
      await Future<void>.delayed(Duration(milliseconds: quick ? 150 : 750));
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, true);
      messenger.showSnackBar(SnackBar(
          content: Text(action == 'approve'
              ? l.t('tc.approvedDone')
              : l.t('tc.rejectedDone'))));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = null);
      final msg = '$e';
      if (msg.contains('already been decided') || msg.contains('no longer exists')) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context, true);
        messenger.showSnackBar(SnackBar(content: Text(l.t('tc.alreadyDecided'))));
        return;
      }
      AppSnackBar.error(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final m = widget.item.raw;
    final cur = '${m['currency'] ?? widget.currency}';
    final role = widget.item.role(l);
    final busy = _busy != null || _stamp != null;

    final facts = <Widget>[];
    if (widget.item.isLeave) {
      facts.addAll([
        _fact(p, l.t('tc.leaveRequest'), _leaveTitle(l, m)),
        _fact(p, l.t('tc.leaveDates'),
            RequestsFeed.range(l, m['from_date'], m['to_date'])),
        if (m['balance'] != null)
          _fact(p, l.t('tc.balanceNow'),
              l.tf('tc.nDays', {'n': Fmt.num1(m['balance'])})),
        if ('${m['description'] ?? ''}'.trim().isNotEmpty)
          _fact(p, l.t('tc.employeeReason'), '${m['description']}'.trim()),
      ]);
    } else {
      final items = (m['items'] as List? ?? const [])
          .map((x) => Map<String, dynamic>.from(x as Map))
          .toList();
      facts.add(Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: PrintLabel(l.t('tc.claimItems'), size: 12),
      ));
      for (final it in items) {
        final type = '${it['expense_type'] ?? ''}';
        facts.add(Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration:
              BoxDecoration(border: Border(bottom: BorderSide(color: p.rule))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.expenseTypeLabels[type] ?? type,
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600, color: p.ink)),
                Text(
                    [
                      if ('${it['description'] ?? ''}'.trim().isNotEmpty)
                        '${it['description']}'.trim(),
                      if (Fmt.parse(it['expense_date']) != null)
                        l.dayMonth(Fmt.parse(it['expense_date'])!),
                    ].join(l.isArabic ? '، ' : ', '),
                    style: TextStyle(fontSize: 13, color: p.muted)),
              ]),
            ),
            StampText(Fmt.moneyCur(it['amount'], cur), size: 15),
          ]),
        ));
      }
      facts.add(Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(children: [
          Expanded(child: PrintLabel(l.t('tc.claimTotal'))),
          StampText(Fmt.moneyCur(m['total_claimed_amount'], cur), size: 20),
        ]),
      ));
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: SingleChildScrollView(
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(clipBehavior: Clip.none, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SheetHeader(widget.item.employeeName,
                      size: 19,
                      trailing: TextButton(
                          onPressed: busy ? null : () => Navigator.pop(context, false),
                          child: Text(l.t('cancel')))),
                  if (role.isNotEmpty)
                    Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: MetaText(role)),
                  ...facts,
                ]),
                if (_stamp != null)
                  PositionedDirectional(
                    top: 44,
                    end: 36,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 1.6, end: 1),
                      duration: MediaQuery.of(context).disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      builder: (_, s, child) => Transform.scale(scale: s, child: child),
                      child: InkStamp(_stamp!,
                          color: _stamp == l.t('tc.sApproved') ? p.approve : p.reject,
                          fontSize: 22,
                          border: 3,
                          hPad: 12,
                          tilt: -8),
                    ),
                  ),
              ]),
              if (_rejecting) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _reason,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 4,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                      labelText: l.t('tc.rejectReason'), alignLabelWithHint: true),
                ),
              ],
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: p.reject,
                        side: BorderSide(color: p.reject, width: 1.5),
                        minimumSize: const Size(0, 50)),
                    onPressed: busy
                        ? null
                        : () => _rejecting
                            ? _decide('reject')
                            : setState(() => _rejecting = true),
                    child: _busy == 'reject'
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: p.reject))
                        : Text(_rejecting ? l.t('tc.confirmReject') : l.t('tc.reject')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: p.approve,
                        foregroundColor: p.sheet,
                        minimumSize: const Size(0, 50)),
                    onPressed: busy || _rejecting ? null : () => _decide('approve'),
                    child: _busy == 'approve'
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: p.sheet))
                        : Text(l.t('tc.approve')),
                  ),
                ),
              ]),
            ]),
      ),
    );
  }

  Widget _fact(PaperColors p, String label, String value, {bool stamped = false}) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: FactBlock(label, value, stamped: stamped),
      );
}
