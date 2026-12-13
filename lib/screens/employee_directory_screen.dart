import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../services/erpnext_api_service.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paper.dart';

/// Company directory, printed like a phone list: a search field, then names
/// grouped under their first letter on ruled sheets.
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
  String _query = '';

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
    try {
      _employees = await _api.getAllEmployees();
      _employees.sort((a, b) => (a['employee_name'] ?? '')
          .toString()
          .compareTo((b['employee_name'] ?? '').toString()));
    } catch (e) {
      debugPrint('EmployeeDirectory: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  List<dynamic> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _employees;
    return _employees.where((e) {
      return [e['employee_name'], e['designation'], e['department']]
          .any((v) => (v ?? '').toString().toLowerCase().contains(q));
    }).toList();
  }

  void _open(Map<String, dynamic> emp) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _EmployeeSheet(api: _api, employee: emp),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final list = _filtered;

    // Group by first letter, keeping the sorted order.
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final e in list) {
      final name = (e['employee_name'] ?? '').toString().trim();
      final key = name.isEmpty ? '#' : name.characters.first.toUpperCase();
      groups.putIfAbsent(key, () => []).add(Map<String, dynamic>.from(e));
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.t('employeeDirectory'))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l.t('searchEmployees'),
              prefixIcon: Icon(Icons.search, color: p.muted),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l.t('tc.clearSearch'),
                      icon: Icon(Icons.close, color: p.muted),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            color: p.print,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                if (_loading)
                  const PaperLoading()
                else if (list.isEmpty)
                  PaperSheet(
                      child: PaperEmpty(
                          title: l.t('noEmployeesFound'),
                          hint: _query.isEmpty ? null : l.t('tc.tryOtherName')))
                else ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MetaText(
                        l.tf('tc.nEmployees', {'n': '${list.length}'})),
                  ),
                  for (final g in groups.entries) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
                      child: PrintLabel(g.key, size: 15),
                    ),
                    PaperSheet(
                      child: Column(children: [
                        for (var i = 0; i < g.value.length; i++)
                          _row(l, p, g.value[i],
                              last: i == g.value.length - 1),
                      ]),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
              ],
            ),
          ),
        ),
      ]),
    );
  }

  Widget _row(AppLocalizations l, PaperColors p, Map<String, dynamic> e,
      {required bool last}) {
    final role = Fmt.clean(e['designation']);
    final dept = Fmt.clean(e['department']);
    final sub = [role, dept].where((s) => s.isNotEmpty).join('، ');
    return RuledRow(
      last: last,
      onTap: () => _open(e),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e['employee_name'] ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: p.ink)),
            if (sub.isNotEmpty)
              Text(sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: p.muted)),
          ]),
        ),
        Icon(Icons.chevron_right, size: 20, color: p.faint),
      ]),
    );
  }
}

/// Bottom sheet: the employee's card, fetched in full on open.
class _EmployeeSheet extends StatefulWidget {
  final ErpNextApiService api;
  final Map<String, dynamic> employee;
  const _EmployeeSheet({required this.api, required this.employee});

  @override
  State<_EmployeeSheet> createState() => _EmployeeSheetState();
}

class _EmployeeSheetState extends State<_EmployeeSheet> {
  bool _loading = true;
  Map<String, dynamic> _detail = {};

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    try {
      _detail = await widget.api.getEmployee(widget.employee['name']);
    } catch (e) {
      debugPrint('EmployeeDetail: $e');
      _detail = widget.employee;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _launch(Uri uri) async {
    try {
      await launchUrl(uri);
    } catch (e) {
      if (mounted) AppSnackBar.error(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final e = _loading ? widget.employee : _detail;
    final phone = (e['cell_number'] ?? e['cell_phone'] ?? '').toString().trim();
    final email = (e['company_email'] ?? '').toString().trim();
    final joined = Fmt.parse(e['date_of_joining']);
    final role = Fmt.clean(e['designation']);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      expand: false,
      builder: (ctx, sc) => ListView(
        controller: sc,
        padding:
            EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.paddingOf(ctx).bottom + 20),
        children: [
          SheetHeader(e['employee_name'] ?? '', size: 21),
          if (role.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(role, style: TextStyle(fontSize: 15, color: p.muted)),
          ],
          const SizedBox(height: 16),
          if (_loading)
            const PaperLoading()
          else ...[
            Wrap(spacing: 28, runSpacing: 14, children: [
              if (Fmt.clean(e['department']).isNotEmpty)
                FactBlock(l.t('tc.department'), Fmt.clean(e['department'])),
              if (Fmt.clean(e['company']).isNotEmpty)
                FactBlock(l.t('company'), Fmt.clean(e['company'])),
              if (joined != null)
                FactBlock(l.t('tc.joined'), l.dayMonth(joined, year: true)),
            ]),
            if (phone.isNotEmpty || email.isNotEmpty) ...[
              const SizedBox(height: 18),
              PrintLabel(l.t('tc.contact')),
              const SizedBox(height: 2),
              if (phone.isNotEmpty)
                _contact(p, phone, l.t('tc.call'),
                    () => _launch(Uri(scheme: 'tel', path: phone)),
                    last: email.isEmpty),
              if (email.isNotEmpty)
                _contact(p, email, l.t('tc.writeEmail'),
                    () => _launch(Uri(scheme: 'mailto', path: email)),
                    last: true),
            ],
          ],
        ],
      ),
    );
  }

  Widget _contact(PaperColors p, String value, String action, VoidCallback onTap,
          {required bool last}) =>
      RuledRow(
        last: last,
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(value,
                  textAlign: Directionality.of(context) == TextDirection.rtl
                      ? TextAlign.right
                      : TextAlign.left,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, color: p.ink)),
            ),
          ),
          TextButton(onPressed: onTap, child: Text(action)),
        ]),
      );
}
