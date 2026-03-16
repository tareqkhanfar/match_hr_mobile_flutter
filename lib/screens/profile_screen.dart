import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import 'expense_screen.dart';
import 'salary_screen.dart';
import 'shift_screen.dart';
import 'advance_screen.dart';
import 'employee_directory_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _api = ErpNextApiService();
  Map<String, dynamic>? _detail;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final eid = context.read<AuthProvider>().employeeId;
      if (eid.isNotEmpty) _detail = await _api.getDoc('Employee', eid);
    } catch (e) {
      debugPrint('Profile: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _logout() async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l.t('logout')),
        content: Text(l.t('areYouSure')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.t('cancel'))),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
              child: Text(l.t('logout'))),
        ],
      ),
    );
    if (ok == true && mounted) {
      await context.read<AuthProvider>().logout();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (_) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final l = AppLocalizations.of(context);
    final locale = context.watch<LocaleProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('myProfile')),
        automaticallyImplyLeading: false,
        actions: [
          // Language toggle in profile app bar
          TextButton.icon(
            onPressed: () => locale.toggle(),
            icon: const Icon(Icons.language, color: Colors.white, size: 18),
            label: Text(l.t('language'),
                style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
          IconButton(
              icon: const Icon(Icons.logout_rounded), onPressed: _logout),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
              decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      colors: [AppTheme.primaryDark, AppTheme.primary]),
                  borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32))),
              child: Column(children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(
                      auth.employeeName.isNotEmpty
                          ? auth.employeeName[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                          fontSize: 36,
                          color: Colors.white,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 14),
                Text(auth.employeeName,
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Text(auth.designation,
                    style: TextStyle(
                        fontSize: 15,
                        color: Colors.white.withValues(alpha: 0.8))),
                Text(auth.department,
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.6))),
              ]),
            ),
            const SizedBox(height: 20),
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator())
            else if (_detail != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.dividerColor)),
                  child: Column(children: [
                    _tile(Icons.badge_outlined, l.t('employeeId'),
                        _detail!['name'] ?? '-'),
                    const Divider(height: 1),
                    _tile(Icons.email_outlined, l.t('email'),
                        _detail!['company_email'] ??
                            _detail!['personal_email'] ??
                            '-'),
                    const Divider(height: 1),
                    _tile(Icons.phone_outlined, l.t('phone'),
                        _detail!['cell_phone'] ?? '-'),
                    const Divider(height: 1),
                    _tile(Icons.business, l.t('company'),
                        _detail!['company'] ?? '-'),
                    const Divider(height: 1),
                    _tile(Icons.calendar_today, l.t('dateOfJoining'),
                        DateHelper.formatDate(_detail!['date_of_joining'])),
                    const Divider(height: 1),
                    _tile(Icons.work_outline, l.t('employmentType'),
                        _detail!['employment_type'] ?? '-'),
                    if (_detail!['reports_to'] != null) ...[
                      const Divider(height: 1),
                      _tile(Icons.supervisor_account, l.t('reportsTo'),
                          _detail!['reports_to'] ?? '-'),
                    ],
                  ]),
                ),
              ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.dividerColor)),
                child: Column(children: [
                  _menu(Icons.receipt_long_outlined, l.t('expenseClaims'),
                      l.t('submitAndTrack'),
                      () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ExpenseScreen()))),
                  const Divider(height: 1),
                  _menu(Icons.account_balance_wallet_outlined,
                      l.t('salarySlips'), l.t('viewPayroll'),
                      () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const SalaryScreen()))),
                  const Divider(height: 1),
                  _menu(Icons.schedule, l.t('shifts'), l.t('shiftSchedule'),
                      () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ShiftScreen()))),
                  const Divider(height: 1),
                  _menu(Icons.money, l.t('advances'), l.t('employeeAdvances'),
                      () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const AdvanceScreen()))),
                  const Divider(height: 1),
                  _menu(Icons.people_outline, l.t('employeeDirectory'), l.t('allEmployees'),
                      () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const EmployeeDirectoryScreen()))),
                  const Divider(height: 1),
                  _menu(Icons.logout_rounded, l.t('logout'), l.t('signOut'),
                      _logout,
                      red: true),
                ]),
              ),
            ),
            const SizedBox(height: 32),
            const Text('Match HR v1.0.0',
                style: TextStyle(fontSize: 12, color: AppTheme.textLight)),
            Text(l.t('poweredByErpNext'),
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textLight)),
            const SizedBox(height: 100),
          ]),
        ),
      ),
    );
  }

  Widget _tile(IconData ic, String label, String v) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(ic, size: 20, color: AppTheme.primary),
          const SizedBox(width: 14),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(v,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600)),
          ])),
        ]),
      );

  Widget _menu(IconData ic, String title, String sub, VoidCallback tap,
          {bool red = false}) =>
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: (red ? AppTheme.error : AppTheme.primary)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(ic,
                size: 20, color: red ? AppTheme.error : AppTheme.primary)),
        title: Text(title,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: red ? AppTheme.error : AppTheme.textPrimary)),
        subtitle: Text(sub,
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        trailing: Icon(Icons.chevron_right,
            color: red ? AppTheme.error : AppTheme.textLight),
        onTap: tap,
      );
}
