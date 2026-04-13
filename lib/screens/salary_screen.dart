import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class SalaryScreen extends StatefulWidget {
  const SalaryScreen({super.key});
  @override
  State<SalaryScreen> createState() => _SalaryScreenState();
}

class _SalaryScreenState extends State<SalaryScreen> {
  final _api = ErpNextApiService();
  bool _loading = true;
  List<dynamic> _slips = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _slips = await _api
          .getSalarySlips(context.read<AuthProvider>().employeeId);
    } catch (e) {
      debugPrint('Salary: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _showDetail(String name) async {
    final l = AppLocalizations.of(context);
    final currency = context.read<AuthProvider>().currency;
    try {
      final slip = await _api.getDoc('Salary Slip', name);
      if (!mounted) return;
      final earnings = (slip['earnings'] as List?) ?? [];
      final deductions = (slip['deductions'] as List?) ?? [];
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => DraggableScrollableSheet(
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (ctx, sc) => SingleChildScrollView(
            controller: sc,
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(
                  child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: AppTheme.dividerColor,
                          borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Text(l.t('salarySlipDetails'),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppTheme.primary, Color(0xFF1A6FB5)]),
                    borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  Text(l.t('netPay'),
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 14)),
                  Text(
                      '${DateHelper.formatCurrency(slip['net_pay'])} $currency',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800)),
                ]),
              ),
              const SizedBox(height: 16),
              if (slip['start_date'] != null || slip['end_date'] != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(children: [
                    Text(l.t('salaryPeriod'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(
                        '${DateHelper.formatDate(slip['start_date'])} — ${DateHelper.formatDate(slip['end_date'])}',
                        style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary))),
                  ]),
                ),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _statCol(l.t('totalWorkingDays'), '${slip['total_working_days'] ?? '-'}'),
                _statCol(l.t('paymentDays'), '${slip['payment_days'] ?? '-'}'),
                _statCol(l.t('absentDays'), '${(slip['absent_days'] ?? 0)}'),
              ]),
              const SizedBox(height: 24),
              Text(l.t('earnings'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...earnings
                  .map((e) => _row(e['salary_component'] ?? '', e['amount'], true, currency)),
              const Divider(height: 24),
              _row(l.t('totalEarnings'), slip['gross_pay'], true, currency, bold: true),
              const SizedBox(height: 20),
              Text(l.t('deductions'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...deductions
                  .map((d) => _row(d['salary_component'] ?? '', d['amount'], false, currency)),
              const Divider(height: 24),
              _row(l.t('totalDeductions'), slip['total_deduction'], false, currency,
                  bold: true),
              const SizedBox(height: 32),
            ]),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Detail: $e');
    }
  }

  Widget _statCol(String label, String value) => Column(children: [
        Text(value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
      ]);

  Widget _row(String label, dynamic amount, bool earn, String currency, {bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
          Text(
              '${earn ? '+' : '-'}${DateHelper.formatCurrency(amount)} $currency',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                  color: earn ? AppTheme.success : AppTheme.error)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final currency = context.watch<AuthProvider>().currency;
    return Scaffold(
      appBar: AppBar(title: Text(l.t('salarySlips'))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _slips.isEmpty
                ? EmptyState(
                    icon: Icons.account_balance_wallet,
                    title: l.t('noSalarySlips'),
                    subtitle: l.t('salarySlipsHere'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _slips.length,
                    itemBuilder: (_, i) {
                      final s = _slips[i];
                      return InkWell(
                        onTap: () => _showDetail(s['name']),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.dividerColor)),
                          child: Row(children: [
                            Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: AppTheme.accent.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12)),
                                child: const Icon(Icons.account_balance_wallet,
                                    color: AppTheme.accent, size: 22)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        DateHelper.formatDate(s['posting_date']),
                                        style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 4),
                                    Text(
                                        '${l.t('grossPay')}: ${DateHelper.formatCurrency(s['gross_pay'])} $currency',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary)),
                                  ]),
                            ),
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                      '${DateHelper.formatCurrency(s['net_pay'])} $currency',
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800)),
                                  Text(l.t('netPay'),
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textSecondary)),
                                ]),
                          ]),
                        ),
                      );
                    }),
      ),
    );
  }
}
