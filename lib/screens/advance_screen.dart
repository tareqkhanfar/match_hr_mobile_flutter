import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../l10n/app_localizations.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class AdvanceScreen extends StatefulWidget {
  const AdvanceScreen({super.key});
  @override
  State<AdvanceScreen> createState() => _AdvanceScreenState();
}

class _AdvanceScreenState extends State<AdvanceScreen> {
  final _api = ErpNextApiService();
  bool _loading = true;
  List<dynamic> _advances = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _advances = await _api
          .getEmployeeAdvances(context.read<AuthProvider>().employeeId);
    } catch (e) {
      debugPrint('Advances: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Color _statusIconColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'paid':
        return AppTheme.success;
      case 'unpaid':
      case 'draft':
        return AppTheme.warning;
      case 'claimed':
        return AppTheme.primary;
      case 'returned':
        return AppTheme.accent;
      case 'cancelled':
        return AppTheme.textLight;
      default:
        return AppTheme.accentOrange;
    }
  }

  IconData _statusIcon(String? status) {
    switch (status?.toLowerCase()) {
      case 'paid':
        return Icons.check_circle_outline;
      case 'unpaid':
        return Icons.hourglass_empty;
      case 'draft':
        return Icons.edit_note;
      case 'claimed':
        return Icons.receipt_long;
      case 'returned':
        return Icons.undo;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.account_balance_wallet;
    }
  }

  void _showDetail(Map<String, dynamic> adv) {
    final l = AppLocalizations.of(context);
    final status = adv['status'] ?? 'Draft';
    final iconColor = _statusIconColor(status);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        maxChildSize: 0.85,
        minChildSize: 0.35,
        expand: false,
        builder: (ctx, sc) => SingleChildScrollView(
          controller: sc,
          padding: const EdgeInsets.all(24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Drag handle
            Center(
                child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: AppTheme.dividerColor,
                        borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            // Header
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(_statusIcon(status), color: iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(adv['name'] ?? '',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      Text(DateHelper.formatDate(adv['posting_date']),
                          style: const TextStyle(
                              fontSize: 13, color: AppTheme.textSecondary)),
                    ]),
              ),
              StatusBadge(
                  status: status, localizedLabel: l.localizeStatus(status)),
            ]),
            const SizedBox(height: 24),
            // Purpose
            if ((adv['purpose'] ?? '').toString().isNotEmpty) ...[
              Text(l.t('purpose'),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(adv['purpose'].toString(),
                  style: const TextStyle(
                      fontSize: 13, color: AppTheme.textSecondary)),
              const SizedBox(height: 20),
            ],
            // Amount details
            _amountRow(l.t('advanceAmount'), adv['advance_amount'],
                AppTheme.primary, context.read<AuthProvider>().currency),
            _amountRow(
                l.t('paidAmount'), adv['paid_amount'], AppTheme.success, context.read<AuthProvider>().currency),
            _amountRow(l.t('claimedAmount'), adv['claimed_amount'],
                AppTheme.accentOrange, context.read<AuthProvider>().currency),
            _amountRow(l.t('returnAmount'), adv['return_amount'],
                AppTheme.textSecondary, context.read<AuthProvider>().currency),
            const SizedBox(height: 32),
          ]),
        ),
      ),
    );
  }

  Widget _amountRow(String label, dynamic amount, Color color, String currency) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(10)),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 13, color: AppTheme.textSecondary)),
            Text('${DateHelper.formatCurrency(amount)} $currency',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: color)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('advances'))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _advances.isEmpty
                ? EmptyState(
                    icon: Icons.account_balance_wallet,
                    title: l.t('noAdvances'),
                    subtitle: l.t('advancesWillAppear'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    itemCount: _advances.length,
                    itemBuilder: (_, i) {
                      final adv = _advances[i];
                      final status = adv['status'] ?? 'Draft';
                      final iconColor = _statusIconColor(status);

                      return InkWell(
                        onTap: () => _showDetail(adv),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: AppTheme.dividerColor)),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                        color: iconColor
                                            .withValues(alpha: 0.1),
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                    child: Icon(_statusIcon(status),
                                        color: iconColor, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                              (adv['purpose'] ?? adv['name'] ?? '')
                                                  .toString(),
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight:
                                                      FontWeight.w700),
                                              maxLines: 2,
                                              overflow:
                                                  TextOverflow.ellipsis),
                                          Text(
                                              DateHelper.formatDate(
                                                  adv['posting_date']),
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppTheme
                                                      .textSecondary)),
                                        ]),
                                  ),
                                  StatusBadge(
                                      status: status,
                                      localizedLabel:
                                          l.localizeStatus(status)),
                                ]),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                      color: AppTheme.surface,
                                      borderRadius:
                                          BorderRadius.circular(10)),
                                  child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(l.t('advanceAmount'),
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: AppTheme
                                                    .textSecondary)),
                                        Text(
                                            '${DateHelper.formatCurrency(adv['advance_amount'])} ${context.read<AuthProvider>().currency}',
                                            style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight:
                                                    FontWeight.w700)),
                                      ]),
                                ),
                              ]),
                        ),
                      );
                    }),
      ),
    );
  }
}
