import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paper.dart';

/// Expense claim as a printed form. Pops `true` once sent.
class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({super.key});

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _api = ErpNextApiService();
  final _amount = TextEditingController();
  final _desc = TextEditingController();

  bool _loading = true;
  bool _sending = false;
  List<String> _types = [];
  String? _approverName;

  String? _type;
  DateTime _date = DateTime.now();
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _amount.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final eid = context.read<AuthProvider>().employeeId;
    final r = await Future.wait<dynamic>([
      _api.getExpenseClaimTypes().catchError((_) => <String>[]),
      _api.getExpenseApprovalDetails(eid).catchError((_) => <String, dynamic>{}),
    ]);
    if (!mounted) return;
    setState(() {
      _types = List<String>.from(r[0] as List);
      final a = r[1] as Map;
      _approverName = ((a['expense_approver_name'] ?? a['expense_approver']) as String?)
          ?.trim();
      if (_types.length == 1) _type = _types.first;
      _loading = false;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final amount = double.tryParse(_amount.text.replaceAll(',', '').trim()) ?? 0;
    if (_type == null) return setState(() => _error = l.t('tc.expenseType'));
    if (amount <= 0) return setState(() => _error = l.t('tc.enterAmount'));
    final auth = context.read<AuthProvider>();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await _api.createExpenseClaim(
        employee: auth.employeeId,
        postingDate: Fmt.ymd(DateTime.now()),
        company: auth.company.isEmpty ? null : auth.company,
        expenses: [
          {
            'expense_type': _type,
            'amount': amount,
            'description': _desc.text.trim(),
            'expense_date': Fmt.ymd(_date),
          }
        ],
      );
      if (!mounted) return;
      AppSnackBar.success(context, l.t('tc.expenseSent'));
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
    final currency = context.watch<AuthProvider>().currency;

    return Scaffold(
      appBar: AppBar(title: Text(l.t('tc.tExpense'))),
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
                        SheetHeader(l.t('tc.expenseForm'), size: 21),
                        const SizedBox(height: 16),
                        PrintLabel(l.t('tc.expenseType')),
                        const SizedBox(height: 4),
                        for (var i = 0; i < _types.length; i++)
                          TickRow(
                            label: l.expenseTypeLabels[_types[i]] ?? _types[i],
                            checked: _type == _types[i],
                            last: i == _types.length - 1,
                            onTap: () => setState(() {
                              _type = _types[i];
                              _error = null;
                            }),
                          ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _amount,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                          ],
                          textDirection: TextDirection.ltr,
                          style: Paper.stamp(size: 20, color: p.stamp),
                          decoration: InputDecoration(
                            labelText: l.t('tc.amount'),
                            suffixText: Fmt.symbol(currency),
                          ),
                        ),
                        const SizedBox(height: 16),
                        PrintLabel(l.t('tc.expenseDate')),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 200,
                          child: DateBoxes(
                              date: _date,
                              semanticLabel: l.t('tc.expenseDate'),
                              onTap: _pickDate),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _desc,
                          minLines: 2,
                          maxLines: 4,
                          decoration: InputDecoration(
                              labelText: l.t('tc.description'),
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
                    if ((_approverName ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(l.tf('tc.goesTo', {'name': _approverName}),
                            style: TextStyle(fontSize: 13, color: p.muted)),
                      ),
                    FilledButton(
                      onPressed: _sending ? null : _send,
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
}
