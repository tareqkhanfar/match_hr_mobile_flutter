import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});
  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  final _api = ErpNextApiService();
  bool _loading = true;
  List<dynamic> _expenses = [];
  List<String> _expenseTypes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final eid = context.read<AuthProvider>().employeeId;
      final results = await Future.wait([
        _api.getExpenseClaims(eid),
        _api.getExpenseClaimTypes().catchError((_) => <String>[]),
      ]);
      _expenses = results[0];
      _expenseTypes = List<String>.from(results[1]);
    } catch (e) {
      debugPrint('Expense: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  void _showCreate() {
    final l = AppLocalizations.of(context);
    String? type;
    final amt = TextEditingController();
    final desc = TextEditingController();
    DateTime date = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Text(l.t('newExpenseClaim'),
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close))
                  ]),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    value: type,
                    decoration: InputDecoration(
                        labelText: l.t('expenseType'),
                        prefixIcon: const Icon(Icons.category_outlined)),
                    items: _expenseTypes
                        .map((type) => DropdownMenuItem(
                            value: type, child: Text(type)))
                        .toList(),
                    onChanged: (v) => set(() => type = v),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: amt,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                        labelText: l.t('amount'),
                        prefixIcon: const Icon(Icons.attach_money)),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today,
                        color: AppTheme.primary),
                    title: Text(
                        DateHelper.formatDate(date.toIso8601String().split('T')[0])),
                    subtitle: Text(l.t('expenseDate')),
                    onTap: () async {
                      final d = await showDatePicker(
                          context: ctx,
                          initialDate: date,
                          firstDate: DateTime.now()
                              .subtract(const Duration(days: 90)),
                          lastDate: DateTime.now());
                      if (d != null) set(() => date = d);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: desc,
                    maxLines: 3,
                    decoration: InputDecoration(
                        labelText: l.t('description'),
                        alignLabelWithHint: true),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () =>
                        _submitExpense(type, amt.text, desc.text, date),
                    child: Text(l.t('submitExpense')),
                  ),
                ]),
          ),
        ),
      ),
    );
  }

  Future<void> _submitExpense(
      String? type, String amount, String desc, DateTime date) async {
    final l = AppLocalizations.of(context);
    if (type == null || amount.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.t('fillRequired'))));
      return;
    }
    Navigator.pop(context);
    try {
      await _api.createDoc('Expense Claim', {
        'employee': context.read<AuthProvider>().employeeId,
        'expense_type': type,
        'posting_date': date.toIso8601String().split('T')[0],
        'expenses': [
          {
            'expense_type': type,
            'amount': double.tryParse(amount) ?? 0,
            'description': desc,
            'expense_date': date.toIso8601String().split('T')[0]
          }
        ]
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(l.t('expenseCreated')),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating));
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${l.t('error')}: $e'),
            backgroundColor: AppTheme.error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('expenseClaims'))),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _showCreate,
          icon: const Icon(Icons.add),
          label: Text(l.t('newClaim'))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _expenses.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long,
                    title: l.t('noExpenses'),
                    subtitle: l.t('createFirstExpense'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    itemCount: _expenses.length,
                    itemBuilder: (_, i) {
                      final e = _expenses[i];
                      final status = e['approval_status'] ?? 'Draft';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.dividerColor)),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                        color: AppTheme.accentOrange
                                            .withValues(alpha: 0.1),
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                    child: const Icon(Icons.receipt,
                                        color: AppTheme.accentOrange,
                                        size: 20)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(e['name'] ?? '',
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700)),
                                        Text(
                                            DateHelper.formatDate(
                                                e['posting_date']),
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.textSecondary)),
                                      ]),
                                ),
                                StatusBadge(
                                    status: status,
                                    localizedLabel: l.localizeStatus(status)),
                              ]),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                    color: AppTheme.surface,
                                    borderRadius: BorderRadius.circular(10)),
                                child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(l.t('claimedAmount'),
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: AppTheme.textSecondary)),
                                      Text(
                                          '\$${DateHelper.formatCurrency(e['total_claimed_amount'])}',
                                          style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700)),
                                    ]),
                              ),
                            ]),
                      );
                    }),
      ),
    );
  }
}
