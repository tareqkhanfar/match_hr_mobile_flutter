import '../l10n/app_localizations.dart';
import '../providers/settings_provider.dart';
import '../utils/format.dart';
import 'erpnext_api_service.dart';

enum RequestKind { leave, expense, advance, overtime }

/// Which ink a stamp is printed in.
enum StampTone { approve, reject, pending, muted, faint, print }

/// One row in "طلباتي": either waiting for a signature or already stamped.
class RequestItem {
  final RequestKind kind;
  final String name;
  final String title;
  final String sub;
  final DateTime date;
  final String? signer; // set when waiting for a signature
  final String? stampLabel;
  final StampTone tone;
  final Map<String, dynamic> raw;

  const RequestItem({
    required this.kind,
    required this.name,
    required this.title,
    required this.sub,
    required this.date,
    this.signer,
    this.stampLabel,
    this.tone = StampTone.muted,
    required this.raw,
  });

  bool get pending => signer != null;
}

/// Loads leave, expense, advance and overtime documents into one list,
/// newest first. Sections hidden in Settings are skipped.
class RequestsFeed {
  RequestsFeed._();
  static final _api = ErpNextApiService();

  static Future<List<RequestItem>> load({
    required String employee,
    required String currency,
    required AppLocalizations l,
    required SettingsProvider settings,
  }) async {
    Future<T> safe<T>(Future<T> f, T fallback) =>
        f.catchError((Object _) => fallback);

    final wantLeave = settings.isVisible(AppSection.leaves);
    final wantExpense = settings.isVisible(AppSection.expenses);
    final wantAdvance = settings.isVisible(AppSection.advances);
    final wantOvertime = settings.isVisible(AppSection.overtime);

    final r = await Future.wait<dynamic>([
      wantLeave ? safe(_api.getLeaveApplications(employee), <dynamic>[]) : Future.value(<dynamic>[]),
      wantExpense ? safe(_api.getExpenseClaims(employee), <dynamic>[]) : Future.value(<dynamic>[]),
      wantAdvance ? safe(_api.getEmployeeAdvances(employee), <dynamic>[]) : Future.value(<dynamic>[]),
      wantOvertime ? safe(_api.getOvertimeSlips(employee), <dynamic>[]) : Future.value(<dynamic>[]),
      wantLeave
          ? safe(_api.getLeaveApprovalDetails(employee), <String, dynamic>{})
          : Future.value(<String, dynamic>{}),
      wantExpense
          ? safe(_api.getExpenseApprovalDetails(employee), <String, dynamic>{})
          : Future.value(<String, dynamic>{}),
    ]);

    final leaveSigner = _str((r[4] as Map)['leave_approver_name']) ??
        _str((r[4] as Map)['leave_approver']) ??
        l.t('tc.manager');
    final expenseSigner = _str((r[5] as Map)['expense_approver_name']) ??
        _str((r[5] as Map)['expense_approver']) ??
        l.t('tc.accounts');

    final items = <RequestItem>[
      for (final m in (r[0] as List).cast<Map>()) _leave(Map<String, dynamic>.from(m), l, leaveSigner),
      for (final m in (r[1] as List).cast<Map>())
        _expense(Map<String, dynamic>.from(m), l, currency, expenseSigner),
      for (final m in (r[2] as List).cast<Map>()) advanceItem(Map<String, dynamic>.from(m), l, currency),
      for (final m in (r[3] as List).cast<Map>()) overtimeItem(Map<String, dynamic>.from(m), l),
    ];
    items.sort((a, b) {
      if (a.pending != b.pending) return a.pending ? -1 : 1;
      return b.date.compareTo(a.date);
    });
    return items;
  }

  static String? _str(Object? v) {
    final s = v?.toString().trim() ?? '';
    return s.isEmpty || s == 'null' ? null : s;
  }

  static DateTime _date(Object? v) => Fmt.parse(v) ?? DateTime(2000);

  static String range(AppLocalizations l, Object? a, Object? b) {
    final da = Fmt.parse(a), db = Fmt.parse(b);
    if (da == null) return '';
    if (db == null || Fmt.sameDay(da, db)) return l.dayMonth(da);
    if (da.month == db.month && da.year == db.year) {
      return l.tf('tc.range', {'a': da.day, 'b': l.dayMonth(db)});
    }
    return l.tf('tc.range', {'a': l.dayMonth(da), 'b': l.dayMonth(db)});
  }

  static String days(AppLocalizations l, Object? n) {
    final v = num.tryParse('${n ?? 0}') ?? 0;
    if (v == 1) return l.t('tc.oneDay');
    return l.tf('tc.nDays', {'n': Fmt.num1(v)});
  }

  static RequestItem _leave(Map<String, dynamic> m, AppLocalizations l, String signer) {
    final status = (m['status'] ?? '').toString();
    final type = (m['leave_type'] ?? '').toString();
    // Isolate the name: leave types are often Latin inside an Arabic line.
    final typeLabel = '\u2068${l.leaveTypeLabels[type] ?? type}\u2069';
    final base = (
      title: '$typeLabel${l.isArabic ? '، ' : ', '}${days(l, m['total_leave_days'])}',
      sub: range(l, m['from_date'], m['to_date']),
    );
    final docstatus = (m['docstatus'] as num?)?.toInt() ?? 0;
    String? label;
    var tone = StampTone.muted;
    String? who;
    switch (status) {
      case 'Approved':
        label = l.t('tc.sApproved');
        tone = StampTone.approve;
        break;
      case 'Rejected':
        label = l.t('tc.sRejected');
        tone = StampTone.reject;
        break;
      case 'Cancelled':
        label = l.t('tc.sCancelled');
        tone = StampTone.faint;
        break;
      default:
        if (docstatus == 2) {
          label = l.t('tc.sCancelled');
          tone = StampTone.faint;
        } else {
          who = signer;
        }
    }
    return RequestItem(
        kind: RequestKind.leave,
        name: '${m['name']}',
        title: base.title,
        sub: base.sub,
        date: _date(m['posting_date'] ?? m['from_date']),
        signer: who,
        stampLabel: label,
        tone: tone,
        raw: m);
  }

  static RequestItem _expense(
      Map<String, dynamic> m, AppLocalizations l, String currency, String signer) {
    final status = (m['status'] ?? '').toString();
    final approval = (m['approval_status'] ?? '').toString();
    String? label;
    var tone = StampTone.muted;
    String? who;
    if (status == 'Cancelled') {
      label = l.t('tc.sCancelled');
      tone = StampTone.faint;
    } else if (status == 'Paid') {
      label = l.t('tc.sPaid');
      tone = StampTone.approve;
    } else if (approval == 'Rejected' || status == 'Rejected') {
      label = l.t('tc.sRejected');
      tone = StampTone.reject;
    } else if (approval == 'Approved') {
      label = l.t('tc.sApproved');
      tone = StampTone.approve;
    } else {
      who = signer;
    }
    return RequestItem(
        kind: RequestKind.expense,
        name: '${m['name']}',
        title: Fmt.moneyCur(m['total_claimed_amount'], currency),
        sub: l.tf('tc.submittedOn', {'d': l.dayMonth(_date(m['posting_date']))}),
        date: _date(m['posting_date']),
        signer: who,
        stampLabel: label,
        tone: tone,
        raw: m);
  }

  static RequestItem advanceItem(
      Map<String, dynamic> m, AppLocalizations l, String currency) {
    final status = (m['status'] ?? '').toString();
    final docstatus = (m['docstatus'] as num?)?.toInt();
    final purpose = _str(m['purpose']);
    String? label;
    var tone = StampTone.muted;
    String? who;
    switch (status) {
      case 'Paid':
        label = l.t('tc.sPaid');
        tone = StampTone.approve;
        break;
      case 'Claimed':
        label = l.t('tc.sClaimed');
        tone = StampTone.approve;
        break;
      case 'Returned':
      case 'Partly Claimed and Returned':
        label = l.t('tc.sReturned');
        tone = StampTone.muted;
        break;
      case 'Cancelled':
        label = l.t('tc.sCancelled');
        tone = StampTone.faint;
        break;
      case 'Unpaid':
        label = l.t('tc.sApproved');
        tone = StampTone.pending;
        break;
      default: // Draft
        if (docstatus == 2) {
          label = l.t('tc.sCancelled');
          tone = StampTone.faint;
        } else {
          who = l.t('tc.manager');
        }
    }
    return RequestItem(
        kind: RequestKind.advance,
        name: '${m['name']}',
        title: Fmt.moneyCur(m['advance_amount'], currency),
        sub: purpose ??
            l.tf('tc.submittedOn', {'d': l.dayMonth(_date(m['posting_date']))}),
        date: _date(m['posting_date']),
        signer: who,
        stampLabel: label,
        tone: tone,
        raw: m);
  }

  static RequestItem overtimeItem(Map<String, dynamic> m, AppLocalizations l) {
    final docstatus = (m['docstatus'] as num?)?.toInt() ?? 0;
    final hours = num.tryParse('${m['total_overtime_duration'] ?? 0}') ?? 0;
    return RequestItem(
        kind: RequestKind.overtime,
        name: '${m['name']}',
        title: l.tf('tc.nHours', {'n': Fmt.num1(hours)}),
        sub: range(l, m['start_date'], m['end_date']),
        date: _date(m['start_date'] ?? m['creation']),
        signer: docstatus == 0 ? l.t('tc.manager') : null,
        stampLabel: docstatus == 1
            ? l.t('tc.sApproved')
            : docstatus == 2
                ? l.t('tc.sCancelled')
                : null,
        tone: docstatus == 1 ? StampTone.approve : StampTone.faint,
        raw: m);
  }
}
