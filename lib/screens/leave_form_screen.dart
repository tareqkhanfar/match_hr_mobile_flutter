import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paper.dart';

/// Leave request as a printed form. Pops `true` once sent.
class LeaveFormScreen extends StatefulWidget {
  const LeaveFormScreen({super.key});

  @override
  State<LeaveFormScreen> createState() => _LeaveFormScreenState();
}

class _LeaveFormScreenState extends State<LeaveFormScreen> {
  final _api = ErpNextApiService();
  final _reason = TextEditingController();

  bool _loading = true;
  bool _sending = false;
  List<String> _types = [];
  Map<String, dynamic> _balances = {};
  String? _approver; // user id
  String? _approverName;

  String? _type;
  DateTime? _from;
  DateTime? _to;
  bool _half = false;
  double? _days;
  int _daysReq = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final eid = context.read<AuthProvider>().employeeId;
    final r = await Future.wait<dynamic>([
      _api
          .getLeaveTypesHrms(eid, date: Fmt.ymd(DateTime.now()))
          .catchError((_) => <String>[]),
      _api.getLeaveBalanceMap(eid).catchError((_) => <String, dynamic>{}),
      _api.getLeaveApprovalDetails(eid).catchError((_) => <String, dynamic>{}),
    ]);
    if (!mounted) return;
    setState(() {
      _types = List<String>.from(r[0] as List);
      _balances = Map<String, dynamic>.from(r[1] as Map);
      final a = r[2] as Map;
      _approver = (a['leave_approver'] as String?)?.trim();
      _approverName = (a['leave_approver_name'] as String?)?.trim();
      if (_types.length == 1) _type = _types.first;
      _loading = false;
    });
  }

  double? _balance(String type) {
    final b = _balances[type];
    if (b is Map) return (b['balance_leaves'] as num?)?.toDouble();
    return null;
  }

  Future<void> _recount() async {
    final type = _type, from = _from, to = _to;
    if (type == null || from == null || to == null || to.isBefore(from)) {
      setState(() => _days = null);
      return;
    }
    final req = ++_daysReq;
    try {
      final n = await _api.getNumberOfLeaveDays(
        employee: context.read<AuthProvider>().employeeId,
        leaveType: type,
        fromDate: Fmt.ymd(from),
        toDate: Fmt.ymd(to),
        halfDay: _half,
        halfDayDate: _half ? Fmt.ymd(to) : null,
      );
      if (mounted && req == _daysReq) setState(() => _days = n);
    } catch (_) {
      if (mounted && req == _daysReq) {
        setState(() => _days = to.difference(from).inDays + 1 - (_half ? .5 : 0));
      }
    }
  }

  Future<void> _pick(bool isFrom) async {
    final now = DateTime.now();
    final initial = (isFrom ? _from : _to) ?? _from ?? now;
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1, now.month, now.day),
      lastDate: DateTime(now.year + 1, now.month, now.day),
    );
    if (d == null) return;
    setState(() {
      if (isFrom) {
        _from = d;
        if (_to == null || _to!.isBefore(d)) _to = d;
      } else {
        _to = d;
      }
      _error = null;
    });
    _recount();
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    if (_type == null) return setState(() => _error = l.t('tc.pickType'));
    if (_from == null || _to == null) {
      return setState(() => _error = l.t('tc.pickDates'));
    }
    if (_to!.isBefore(_from!)) {
      return setState(() => _error = l.t('tc.toBeforeFrom'));
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await _api.createLeaveApplication(
        employee: context.read<AuthProvider>().employeeId,
        leaveType: _type!,
        fromDate: Fmt.ymd(_from!),
        toDate: Fmt.ymd(_to!),
        halfDay: _half,
        halfDayDate: _half ? Fmt.ymd(_to!) : null,
        description: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
        leaveApprover: (_approver?.isEmpty ?? true) ? null : _approver,
        postingDate: Fmt.ymd(DateTime.now()),
      );
      if (!mounted) return;
      AppSnackBar.success(context, l.t('tc.leaveSent'));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        AppSnackBar.error(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final bal = _type == null ? null : _balance(_type!);
    final after = (bal != null && _days != null) ? bal - _days! : null;
    final short = after != null && after < 0;

    return Scaffold(
      appBar: AppBar(title: Text(l.t('tc.tLeave'))),
      body: _loading
          ? const PaperLoading()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              children: [
                PaperSheet(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SheetHeader(l.t('tc.leaveForm'), size: 21),
                        const SizedBox(height: 16),
                        PrintLabel(l.t('tc.leaveType')),
                        const SizedBox(height: 4),
                        if (_types.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text(l.t('tc.noLeaveTypes'),
                                style: TextStyle(fontSize: 14, color: p.muted)),
                          ),
                        for (var i = 0; i < _types.length; i++)
                          TickRow(
                            label: l.leaveTypeLabels[_types[i]] ?? _types[i],
                            checked: _type == _types[i],
                            last: i == _types.length - 1,
                            onTap: () {
                              setState(() {
                                _type = _types[i];
                                _error = null;
                              });
                              _recount();
                            },
                            trailing: _balance(_types[i]) == null
                                ? null
                                : Row(mainAxisSize: MainAxisSize.min, children: [
                                    Text('${l.t('tc.left')} ',
                                        style: TextStyle(
                                            fontSize: 13, color: p.muted)),
                                    StampText(Fmt.num1(_balance(_types[i])),
                                        size: 14, color: p.ink),
                                  ]),
                          ),
                        const SizedBox(height: 16),
                        Row(children: [
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  PrintLabel(l.t('tc.from')),
                                  const SizedBox(height: 4),
                                  DateBoxes(
                                      date: _from,
                                      semanticLabel: l.t('tc.from'),
                                      onTap: () => _pick(true)),
                                ]),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  PrintLabel(l.t('tc.to')),
                                  const SizedBox(height: 4),
                                  DateBoxes(
                                      date: _to,
                                      semanticLabel: l.t('tc.to'),
                                      error: _to != null &&
                                          _from != null &&
                                          _to!.isBefore(_from!),
                                      onTap: () => _pick(false)),
                                ]),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        TickRow(
                          label: l.t('tc.halfDayLast'),
                          checked: _half,
                          radio: false,
                          last: true,
                          onTap: () {
                            setState(() => _half = !_half);
                            _recount();
                          },
                        ),
                        const SizedBox(height: 8),
                        Semantics(
                          liveRegion: true,
                          child: Container(
                            decoration: BoxDecoration(
                              color: short ? p.reject.withValues(alpha: .08) : null,
                              border: Border.all(
                                  color: short ? p.reject : p.print, width: 1.5),
                            ),
                            child: IntrinsicHeight(
                              child: Row(children: [
                                _figure(p, l.t('tc.workingDays'),
                                    _days == null ? '—' : Fmt.num1(_days), p.ink),
                                VerticalDivider(width: 1, color: p.rule),
                                _figure(
                                    p,
                                    l.t('tc.balanceAfter'),
                                    after == null ? '—' : Fmt.num1(after),
                                    short ? p.reject : p.stamp),
                              ]),
                            ),
                          ),
                        ),
                        if (short)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(l.t('tc.balanceShort'),
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.reject)),
                          ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _reason,
                          minLines: 2,
                          maxLines: 4,
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(
                              labelText: l.t('tc.reasonOptional'),
                              alignLabelWithHint: true),
                        ),
                      ]),
                ),
              ],
            ),
      bottomNavigationBar: _loading
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(_error!,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: p.reject)),
                      ),
                    if ((_approverName ?? _approver ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                            l.tf('tc.goesTo',
                                {'name': _approverName ?? _approver}),
                            style: TextStyle(fontSize: 13, color: p.muted)),
                      ),
                    FilledButton(
                      onPressed: _sending || short ? null : _send,
                      child: _sending
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: p.sheet))
                          : Text(l.t('tc.sendForm')),
                    ),
                  ]),
            ),
    );
  }

  Widget _figure(PaperColors p, String label, String value, Color ink) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            PrintLabel(label, size: 12),
            StampText(value, size: 22, color: ink),
          ]),
        ),
      );
}
