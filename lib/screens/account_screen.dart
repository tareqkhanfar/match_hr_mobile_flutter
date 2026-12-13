import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/settings_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/paper.dart';
import 'advance_screen.dart';
import 'employee_directory_screen.dart';
import 'login_screen.dart';
import 'overtime_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'shift_screen.dart';
import 'tasks_screen.dart';

/// "حسابي": the employee badge, then work and app links.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => AccountScreenState();
}

class AccountScreenState extends State<AccountScreen> {
  final _api = ErpNextApiService();
  Map<String, dynamic>? _emp;
  String? _managerName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => reload());
  }

  Future<void> reload() async {
    final eid = context.read<AuthProvider>().employeeId;
    if (eid.isEmpty) return;
    try {
      final emp = await _api.getDoc('Employee', eid);
      String? manager;
      final rt = emp['reports_to']?.toString();
      if (rt != null && rt.isNotEmpty) {
        final r = await _api
            .getList('Employee',
                fields: ['employee_name'], filters: [['name', '=', rt]], limitPageLength: 1)
            .catchError((_) => <dynamic>[]);
        if (r.isNotEmpty) manager = r.first['employee_name']?.toString();
      }
      if (mounted) {
        setState(() {
          _emp = emp;
          _managerName = manager;
        });
      }
    } catch (e) {
      debugPrint('Account: $e');
    }
  }

  static String _clean(Object? v) =>
      (v?.toString() ?? '').replaceAll(RegExp(r' - [A-Za-z0-9]+$'), '').trim();

  Future<void> _push(Widget w) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  Future<void> _signOut() async {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('tc.signOutConfirm')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.t('cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                  backgroundColor: p.reject, minimumSize: const Size(88, 44)),
              child: Text(l.t('tc.signOut'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final s = context.watch<SettingsProvider>();
    context.watch<LocaleProvider>();

    final work = <Widget>[
      if (s.isVisible(AppSection.shifts))
        SheetListTile(title: l.t('tc.shifts'), onTap: () => _push(const ShiftScreen())),
      if (s.isVisible(AppSection.employeeDir))
        SheetListTile(
            title: l.t('tc.directory'),
            onTap: () => _push(const EmployeeDirectoryScreen())),
      if (s.isVisible(AppSection.tasks))
        SheetListTile(title: l.t('tc.tasksLink'), onTap: () => _push(const TasksScreen())),
      if (s.isVisible(AppSection.overtime))
        SheetListTile(
            title: l.t('tc.overtimeLink'), onTap: () => _push(const OvertimeScreen())),
      if (s.isVisible(AppSection.advances))
        SheetListTile(
            title: l.t('tc.advancesLink'), onTap: () => _push(const AdvanceScreen())),
      if (s.isVisible(AppSection.reports))
        SheetListTile(title: l.t('tc.reports'), onTap: () => _push(const ReportsScreen())),
    ];

    return RefreshIndicator(
      onRefresh: reload,
      color: p.print,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            20, MediaQuery.paddingOf(context).top + 12, 20, 24),
        children: [
          PageTitle(l.t('tc.account')),
          const SizedBox(height: 14),
          _badge(l, p),
          ..._contact(l, p),
          if (work.isNotEmpty) ...[
            const SizedBox(height: 18),
            GroupCaption(l.t('tc.work')),
            SheetList(children: work),
          ],
          const SizedBox(height: 18),
          GroupCaption(l.t('tc.app')),
          SheetList(children: [
            SheetListTile(
                title: l.t('tc.settings'), onTap: () => _push(const SettingsScreen())),
            SheetListTile(
              title: l.t('tc.language'),
              value: l.t('tc.languageValue'),
              onTap: () => context.read<LocaleProvider>().toggle(),
            ),
          ]),
          const SizedBox(height: 18),
          SheetList(children: [
            InkWell(
              onTap: _signOut,
              child: Container(
                constraints: const BoxConstraints(minHeight: 50),
                alignment: Alignment.center,
                child: Text(l.t('tc.signOut'),
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600, color: p.reject)),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  /// Phone, email and employment type from the employee record.
  List<Widget> _contact(AppLocalizations l, PaperColors p) {
    final e = _emp ?? const {};
    String v(String k) => (e[k] ?? '').toString().trim();
    final phone = v('cell_number');
    final email = v('company_email').isNotEmpty
        ? v('company_email')
        : (v('prefered_email').isNotEmpty ? v('prefered_email') : v('personal_email'));
    final type = v('employment_type');
    Widget ltr(String s) => Directionality(
        textDirection: TextDirection.ltr,
        child: Text(s,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15, color: p.muted)));
    final rows = <Widget>[
      if (phone.isNotEmpty)
        SheetListTile(title: l.t('tc.phone'), trailing: ltr(phone), chevron: false),
      if (email.isNotEmpty)
        SheetListTile(title: l.t('tc.email'), trailing: Flexible(child: ltr(email)), chevron: false),
      if (type.isNotEmpty)
        SheetListTile(
            title: l.t('tc.employmentType'),
            value: l.t('tc.et$type').startsWith('tc.') ? type : l.t('tc.et$type'),
            chevron: false),
    ];
    if (rows.isEmpty) return const [];
    return [const SizedBox(height: 12), SheetList(children: rows)];
  }

  Widget _badge(AppLocalizations l, PaperColors p) {
    final auth = context.watch<AuthProvider>();
    final e = _emp ?? const {};
    final name = (e['employee_name'] ?? auth.employeeName).toString();
    final role = [
      _clean(e['designation'] ?? auth.designation),
      _clean(e['department'] ?? auth.department),
    ].where((x) => x.isNotEmpty).join(l.isArabic ? '، ' : ', ');
    final joined = Fmt.parse(e['date_of_joining']);
    final shift = _clean(e['default_shift']);
    final image = (e['image'] ?? auth.imageUrl)?.toString();

    final facts = <(String, String)>[
      if ((_managerName ?? '').isNotEmpty) (l.t('tc.reportsTo'), _managerName!),
      if (joined != null) (l.t('tc.joined'), l.dayMonth(joined, year: true)),
      if (shift.isNotEmpty) (l.t('shift'), shift),
    ];

    return Semantics(
      container: true,
      label: l.t('tc.employeeCard'),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.sheet,
          borderRadius: BorderRadius.circular(Paper.sheetRadius),
          border: Border.all(color: p.edge),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            color: p.ink,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(children: [
              Expanded(
                child: Text(l.t('tc.employeeCard'),
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700, color: p.sheet)),
              ),
              StampText(l.tf('tc.no', {'id': auth.employeeId}),
                  size: 12, color: p.sheet),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 76,
                height: 92,
                decoration: BoxDecoration(
                    color: p.desk, border: Border.all(color: p.edge)),
                child: (image == null || image.isEmpty)
                    ? Center(
                        child: Text(
                            name.isEmpty ? '' : name.characters.first,
                            style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: p.muted)))
                    : Image.network(
                        _api.getFileUrl(image),
                        headers: _api.fileHeaders,
                        fit: BoxFit.cover,
                        semanticLabel: l.t('tc.photo'),
                        errorBuilder: (_, __, ___) => const SizedBox(),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name,
                      style: TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w700, color: p.ink)),
                  if (role.isNotEmpty)
                    Text(role, style: TextStyle(fontSize: 14, color: p.muted)),
                  if (facts.isNotEmpty) const SizedBox(height: 6),
                  for (final f in facts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(
                            width: 64,
                            child: Text(f.$1,
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: p.print))),
                        Expanded(
                            child: Text(f.$2,
                                style: TextStyle(fontSize: 13, color: p.ink))),
                      ]),
                    ),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
