import 'package:flutter/material.dart';
import '../services/erpnext_api_service.dart';
import '../l10n/app_localizations.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class EmployeeDirectoryScreen extends StatefulWidget {
  const EmployeeDirectoryScreen({super.key});
  @override
  State<EmployeeDirectoryScreen> createState() =>
      _EmployeeDirectoryScreenState();
}

class _EmployeeDirectoryScreenState extends State<EmployeeDirectoryScreen> {
  final _api = ErpNextApiService();
  final _searchController = TextEditingController();
  bool _loading = true;
  List<dynamic> _employees = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _employees = await _api.getAllEmployees();
    } catch (e) {
      debugPrint('EmployeeDirectory: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  List<dynamic> get _filtered {
    if (_searchQuery.isEmpty) return _employees;
    final q = _searchQuery.toLowerCase();
    return _employees
        .where((e) =>
            (e['employee_name'] ?? '').toString().toLowerCase().contains(q))
        .toList();
  }

  Color _avatarColor(String name) {
    final colors = [
      AppTheme.primary,
      AppTheme.accent,
      AppTheme.accentOrange,
      AppTheme.primaryDark,
      AppTheme.accentDark,
      AppTheme.warning,
    ];
    final index = name.isEmpty ? 0 : name.codeUnitAt(0) % colors.length;
    return colors[index];
  }

  void _showEmployeeDetail(Map<String, dynamic> emp) async {
    final l = AppLocalizations.of(context);
    // Show loading bottom sheet first
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _EmployeeDetailSheet(
        api: _api,
        employee: emp,
        l: l,
        avatarColor: _avatarColor(emp['employee_name'] ?? ''),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final filtered = _filtered;

    return Scaffold(
      appBar: AppBar(title: Text(l.t('employeeDirectory'))),
      body: Column(children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: l.t('searchEmployees'),
              prefixIcon:
                  const Icon(Icons.search, color: AppTheme.textSecondary),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear,
                          color: AppTheme.textSecondary),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
            ),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
        ),
        // Count header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Row(children: [
            Text(
              '${l.t('allEmployees')} (${filtered.length})',
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary),
            ),
          ]),
        ),
        // List
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.people_outline,
                        title: l.t('noEmployeesFound'),
                        subtitle: _searchQuery.isNotEmpty
                            ? l.t('searchEmployees')
                            : l.t('allEmployees'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final emp = filtered[i];
                          final name = emp['employee_name'] ?? '';
                          final designation = emp['designation'] ?? '';
                          final department = emp['department'] ?? '';
                          final initial = name.isNotEmpty
                              ? name[0].toUpperCase()
                              : '?';
                          final color = _avatarColor(name);

                          return InkWell(
                            onTap: () => _showEmployeeDetail(emp),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: AppTheme.dividerColor)),
                              child: Row(children: [
                                // Avatar
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Center(
                                    child: Text(initial,
                                        style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            color: color)),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(name,
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 4),
                                        if (designation.isNotEmpty)
                                          Text(designation,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      AppTheme.textSecondary),
                                              maxLines: 1,
                                              overflow:
                                                  TextOverflow.ellipsis),
                                        if (department.isNotEmpty)
                                          Row(children: [
                                            const Icon(
                                                Icons.business_outlined,
                                                size: 12,
                                                color:
                                                    AppTheme.textLight),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(department,
                                                  style: const TextStyle(
                                                      fontSize: 11,
                                                      color: AppTheme
                                                          .textLight),
                                                  maxLines: 1,
                                                  overflow: TextOverflow
                                                      .ellipsis),
                                            ),
                                          ]),
                                      ]),
                                ),
                                const Icon(Icons.chevron_right,
                                    color: AppTheme.textLight, size: 22),
                              ]),
                            ),
                          );
                        }),
          ),
        ),
      ]),
    );
  }
}

/// Stateful bottom sheet that fetches full employee details on open.
class _EmployeeDetailSheet extends StatefulWidget {
  final ErpNextApiService api;
  final Map<String, dynamic> employee;
  final AppLocalizations l;
  final Color avatarColor;

  const _EmployeeDetailSheet({
    required this.api,
    required this.employee,
    required this.l,
    required this.avatarColor,
  });

  @override
  State<_EmployeeDetailSheet> createState() => _EmployeeDetailSheetState();
}

class _EmployeeDetailSheetState extends State<_EmployeeDetailSheet> {
  bool _loading = true;
  Map<String, dynamic> _detail = {};

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    try {
      _detail = await widget.api.getEmployee(widget.employee['name']);
    } catch (e) {
      debugPrint('EmployeeDetail: $e');
      _detail = widget.employee;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    final emp = _loading ? widget.employee : _detail;
    final name = emp['employee_name'] ?? '';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      expand: false,
      builder: (ctx, sc) => SingleChildScrollView(
        controller: sc,
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: widget.avatarColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(initial,
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: widget.avatarColor)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                    if ((emp['designation'] ?? '').toString().isNotEmpty)
                      Text(emp['designation'],
                          style: const TextStyle(
                              fontSize: 14, color: AppTheme.textSecondary)),
                  ]),
            ),
            if (emp['status'] != null)
              StatusBadge(status: emp['status'], localizedLabel: emp['status']),
          ]),
          const SizedBox(height: 24),
          if (_loading)
            const Center(
                child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ))
          else ...[
            // Details section
            _detailRow(Icons.business_outlined, l.t('department'),
                emp['department'] ?? '-'),
            _detailRow(Icons.badge_outlined, l.t('designation'),
                emp['designation'] ?? '-'),
            _detailRow(Icons.apartment_outlined, l.t('company'),
                emp['company'] ?? '-'),
            if ((emp['cell_phone'] ?? '').toString().isNotEmpty)
              _detailRow(
                  Icons.phone_outlined, l.t('phone'), emp['cell_phone']),
            if ((emp['company_email'] ?? '').toString().isNotEmpty)
              _detailRow(
                  Icons.email_outlined, l.t('email'), emp['company_email']),
            if ((emp['date_of_joining'] ?? '').toString().isNotEmpty)
              _detailRow(Icons.calendar_today_outlined, l.t('startDate'),
                  DateHelper.formatDate(emp['date_of_joining'])),
          ],
          const SizedBox(height: 32),
        ]),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 18, color: AppTheme.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary)),
                  const SizedBox(height: 2),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                ]),
          ),
        ]),
      );
}
