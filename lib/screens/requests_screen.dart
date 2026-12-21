import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../services/erpnext_api_service.dart';
import '../services/requests_feed.dart';
import '../utils/theme.dart';
import '../widgets/paper.dart';
import '../widgets/approval_sheet.dart';
import '../widgets/request_row.dart';
import 'advance_screen.dart';
import 'expense_form_screen.dart';
import 'leave_form_screen.dart';
import 'overtime_screen.dart';

/// "طلباتي": every request with its stamp or its signature line.
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => RequestsScreenState();
}

class RequestsScreenState extends State<RequestsScreen> {
  bool _loading = true;
  List<RequestItem> _items = [];
  List<Approval> _approvals = [];
  RequestKind? _filter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => reload());
  }

  Future<void> reload() async {
    final auth = context.read<AuthProvider>();
    final settings = context.read<SettingsProvider>();
    final l = AppLocalizations.of(context);
    if (auth.employeeId.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = _items.isEmpty);
    // Approvals load beside the feed; servers without the endpoint, and
    // users who approve nothing, simply get no "waiting for you" section.
    final approvals = ErpNextApiService()
        .getPendingApprovals()
        .then(Approval.fromResponse)
        .catchError((Object _) => <Approval>[]);
    try {
      _items = await RequestsFeed.load(
          employee: auth.employeeId,
          currency: auth.currency,
          l: l,
          settings: settings);
    } catch (e) {
      debugPrint('Requests: $e');
    }
    _approvals = (await approvals)
        .where((a) => a.isLeave
            ? settings.isVisible(AppSection.leaves)
            : settings.isVisible(AppSection.expenses))
        .toList();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _open(Widget screen) async {
    final changed = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => screen));
    if (mounted && changed != false) reload();
  }

  Future<void> _decide(Approval a) async {
    final decided = await showApprovalSheet(context, a,
        currency: context.read<AuthProvider>().currency);
    if (!mounted || !decided) return;
    setState(() => _approvals.removeWhere((x) => x.name == a.name));
    reload();
  }

  void _chooseForm() {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final s = context.read<SettingsProvider>();
    final forms = <(String, String, Widget)>[
      if (s.isVisible(AppSection.leaves))
        (l.t('tc.tLeave'), l.t('tc.formLeaveSub'), const LeaveFormScreen()),
      if (s.isVisible(AppSection.expenses))
        (l.t('tc.expenseForm'), l.t('tc.formExpenseSub'), const ExpenseFormScreen()),
      if (s.isVisible(AppSection.advances))
        (l.t('tc.tAdvance'), l.t('tc.formAdvanceSub'), const AdvanceScreen()),
      if (s.isVisible(AppSection.overtime))
        (l.t('tc.tOvertime'), l.t('tc.formOvertimeSub'), const OvertimeScreen()),
    ];

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, MediaQuery.paddingOf(ctx).bottom + 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SheetHeader(l.t('tc.whichForm'),
              size: 19,
              trailing: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l.t('cancel')))),
          for (var i = 0; i < forms.length; i++)
            InkWell(
              onTap: () {
                Navigator.pop(ctx);
                _open(forms[i].$3);
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 62),
                decoration: BoxDecoration(
                    border: i == forms.length - 1
                        ? null
                        : Border(bottom: BorderSide(color: p.rule))),
                child: Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(forms[i].$1,
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: p.ink)),
                          Text(forms[i].$2,
                              style: TextStyle(fontSize: 13, color: p.muted)),
                        ]),
                  ),
                  Icon(Icons.chevron_right, color: p.muted),
                ]),
              ),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final s = context.watch<SettingsProvider>();
    final filters = <(RequestKind?, String)>[
      (null, l.t('tc.fAll')),
      if (s.isVisible(AppSection.leaves)) (RequestKind.leave, l.t('tc.fLeave')),
      if (s.isVisible(AppSection.expenses)) (RequestKind.expense, l.t('tc.fExpense')),
      if (s.isVisible(AppSection.advances)) (RequestKind.advance, l.t('tc.fAdvance')),
      if (s.isVisible(AppSection.overtime)) (RequestKind.overtime, l.t('tc.fOvertime')),
    ];
    final shown =
        _items.where((i) => _filter == null || i.kind == _filter).toList();

    return RefreshIndicator(
      onRefresh: reload,
      color: p.print,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            20, MediaQuery.paddingOf(context).top + 12, 20, 24),
        children: [
          PageTitle(l.t('tc.requests'), actions: [
            FilledButton.icon(
              onPressed: _chooseForm,
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16)),
              icon: LineIcon(LineIcons.plus, size: 18, stroke: 2.4, color: p.sheet),
              label: Text(l.t('tc.newRequest')),
            ),
          ]),
          if (!_loading && _approvals.isNotEmpty) ...[
            const SizedBox(height: 16),
            SectionTitle(l.t('tc.toSign'),
                trailing: StampText('${_approvals.length}', size: 18, color: p.pending)),
            MetaText(l.t('tc.toSignSub')),
            const SizedBox(height: 8),
            PaperSheet(
              borderColor: p.pending,
              child: Column(children: [
                for (var i = 0; i < _approvals.length; i++)
                  ApprovalRow(
                    item: _approvals[i],
                    currency: context.read<AuthProvider>().currency,
                    last: i == _approvals.length - 1,
                    onTap: () => _decide(_approvals[i]),
                  ),
              ]),
            ),
            const SizedBox(height: 20),
            SectionTitle(l.t('tc.requests')),
          ],
          const SizedBox(height: 12),
          FilterTabs<RequestKind?>(
            tabs: filters,
            selected: _filter,
            onSelect: (k) => setState(() => _filter = k),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const PaperLoading()
          else
            PaperSheet(
              child: shown.isEmpty
                  ? PaperEmpty(
                      title: l.t('tc.noRequests'), hint: l.t('tc.noRequestsHint'))
                  : Column(children: [
                      for (var i = 0; i < shown.length; i++)
                        _row(l, p, shown[i], last: i == shown.length - 1),
                    ]),
            ),
        ],
      ),
    );
  }

  Widget _row(AppLocalizations l, PaperColors p, RequestItem r,
      {required bool last}) {
    final Widget? open = switch (r.kind) {
      RequestKind.advance => const AdvanceScreen(),
      RequestKind.overtime => const OvertimeScreen(),
      _ => null,
    };
    return RequestRow(
        item: r, last: last, onTap: open == null ? null : () => _open(open));
  }
}
