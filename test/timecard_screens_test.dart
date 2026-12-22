// Renders the time-card screens against a fake server, in Arabic and English,
// light and dark, iOS and Android, and fails on any layout error (overflow,
// assertion).
//
// Needs the Google Fonts files the app uses, because google_fonts cannot fetch
// them inside tests:  TIMECARD_FONTS=<dir>  with <dir>/gstatic/<sha256>.ttf
// (download from https://fonts.gstatic.com/s/a/<sha256>.ttf). Skipped without it.
// TIMECARD_SHOTS=<dir> also writes PNG screenshots there.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:erpnext_mobile/l10n/app_localizations.dart';
import 'package:erpnext_mobile/providers/auth_provider.dart';
import 'package:erpnext_mobile/providers/license_provider.dart';
import 'package:erpnext_mobile/providers/locale_provider.dart';
import 'package:erpnext_mobile/providers/settings_provider.dart';
import 'package:erpnext_mobile/screens/advance_screen.dart';
import 'package:erpnext_mobile/screens/employee_directory_screen.dart';
import 'package:erpnext_mobile/screens/expense_form_screen.dart';
import 'package:erpnext_mobile/screens/home_screen.dart';
import 'package:erpnext_mobile/screens/leave_form_screen.dart';
import 'package:erpnext_mobile/screens/license_screen.dart';
import 'package:erpnext_mobile/screens/login_screen.dart';
import 'package:erpnext_mobile/screens/notifications_screen.dart';
import 'package:erpnext_mobile/screens/overtime_screen.dart';
import 'package:erpnext_mobile/screens/reports_screen.dart';
import 'package:erpnext_mobile/screens/settings_screen.dart';
import 'package:erpnext_mobile/screens/shift_screen.dart';
import 'package:erpnext_mobile/screens/tasks_screen.dart';
import 'package:erpnext_mobile/utils/format.dart';
import 'package:erpnext_mobile/utils/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuth extends AuthProvider {
  @override
  String get employeeId => 'HR-EMP-0142';
  @override
  String get employeeName => 'محمد سالم';
  @override
  String get designation => 'محاسب';
  @override
  String get department => 'الإدارة المالية - MS';
  @override
  String get company => 'Match Systems';
  @override
  String get currency => 'ILS';
  @override
  String get userEmail => 'employee@example.com';
}

Map<String, dynamic> _day(DateTime d, DateTime today) {
  final key = Fmt.ymd(d);
  final base = <String, dynamic>{
    'date': key,
    'checkins': <dynamic>[],
    'first_checkin': null,
    'last_checkout': null,
    'working_hours': 0,
    'expected_hours': 8,
    'overtime_hours': 0,
    'late_entry': false,
    'late_minutes': 0,
    'early_exit': false,
    'early_exit_minutes': 0,
    'shift': null,
  };
  if (d.weekday == DateTime.friday) {
    return {...base, 'status': 'Holiday', 'holiday_name': 'Friday'};
  }
  if (d.day == 8) {
    return {...base, 'status': 'On Leave', 'leave_type': 'Annual Leave'};
  }
  final isToday = Fmt.sameDay(d, today);
  final inT = d.day == 3 ? '08:21:04' : '07:5${d.day % 9}:10';
  final outT = '16:0${d.day % 7}:30';
  final checkins = [
    {
      'name': 'CHK-$key-1',
      'log_type': 'IN',
      'time': '$key $inT',
      'device_id': 'mobile_app',
      'latitude': 31.9,
      'longitude': 35.2
    },
    if (!isToday)
      {
        'name': 'CHK-$key-2',
        'log_type': 'OUT',
        'time': '$key $outT',
        'device_id': d.day == 6 ? '04:A2:1B:9C' : 'mobile_app',
        'latitude': 31.9,
        'longitude': 35.2
      },
  ];
  return {
    ...base,
    'status': 'Present',
    'shift': 'Morning',
    'checkins': checkins,
    'first_checkin': '$key $inT',
    'last_checkout': isToday ? null : '$key $outT',
    'working_hours': isToday ? 0 : 8.12,
    'late_entry': d.day == 3,
    'late_minutes': d.day == 3 ? 21 : 0,
  };
}

Object? _route(String method, Map<String, dynamic> body) {
  final today = DateTime.now();
  switch (method) {
    case 'attendance.get_checkin_summary':
      final m = (body['month'] as String).split('-').map(int.parse).toList();
      final first = DateTime(m[0], m[1], 1);
      final last = DateTime(m[0], m[1] + 1, 0);
      final days = <Map<String, dynamic>>[];
      for (var d = first;
          !d.isAfter(last) && !d.isAfter(today);
          d = d.add(const Duration(days: 1))) {
        days.add(_day(d, today));
      }
      return {
        'summary': {
          'present': days.where((d) => d['status'] == 'Present').length,
          'late_entries': days.where((d) => d['late_entry'] == true).length,
          'on_leave': days.where((d) => d['status'] == 'On Leave').length,
          'absent': 0,
        },
        'days': days,
      };
    case 'task.get_tasks':
      return [
        {
          'name': 'T1',
          'subject': 'مطابقة كشف البنك لشهر نوفمبر',
          'status': 'Open',
          'priority': 'High',
          'project': 'إقفال 2026',
          'exp_end_date': '2026-12-16'
        },
        {
          'name': 'T2',
          'subject': 'Prepare VAT return draft',
          'status': 'Working',
          'priority': 'Medium',
          'exp_end_date': '2026-12-20'
        },
        {
          'name': 'T3',
          'subject': 'تحديث بيانات الموردين',
          'status': 'Overdue',
          'priority': 'Urgent',
          'exp_end_date': '2026-12-05'
        },
        {'name': 'T4', 'subject': 'أرشفة فواتير أكتوبر', 'status': 'Completed'},
      ];
    case 'notification.get_notifications':
      return [
        {
          'name': 'N1',
          'subject': '<b>خالد عمر</b> وافق على طلب الإجازة HR-LAP-0004',
          'read': 0,
          'creation': DateTime.now()
              .subtract(const Duration(hours: 2))
              .toIso8601String()
        },
        {
          'name': 'N2',
          'subject': 'تم إصدار قسيمة راتب نوفمبر',
          'read': 0,
          'creation': DateTime.now()
              .subtract(const Duration(days: 1))
              .toIso8601String()
        },
        {
          'name': 'N3',
          'subject': 'You were assigned to Prepare VAT return draft',
          'read': 1,
          'creation': DateTime.now()
              .subtract(const Duration(days: 3))
              .toIso8601String()
        },
      ];
    case 'shift.get_shifts':
      final t = DateTime.now();
      return [
        {
          'name': 'SA-2',
          'shift_type': 'الصباحية',
          'start_date': Fmt.ymd(DateTime(t.year, t.month, 1)),
          'end_date': null,
          'start_time': '08:00:00',
          'end_time': '16:00:00'
        },
        {
          'name': 'SA-1',
          'shift_type': 'المسائية',
          'start_date': '2026-09-01',
          'end_date': '2026-10-31',
          'start_time': '14:00:00',
          'end_time': '22:00:00'
        },
      ];
    case 'employee.get_all_employees':
      return [
        {'name': 'E1', 'employee_name': 'أحمد يوسف', 'designation': 'مدير مبيعات - MS', 'department': 'المبيعات - MS'},
        {'name': 'E2', 'employee_name': 'أسماء خليل', 'designation': 'محاسبة', 'department': 'الإدارة المالية - MS'},
        {'name': 'E3', 'employee_name': 'خالد عمر', 'designation': 'المدير المالي', 'department': 'الإدارة المالية - MS'},
        {'name': 'E4', 'employee_name': 'محمد سالم', 'designation': 'محاسب', 'department': 'الإدارة المالية - MS'},
        {'name': 'E5', 'employee_name': 'منى حداد', 'designation': 'موارد بشرية', 'department': 'الموارد البشرية - MS'},
      ];
    case 'employee.get_employee':
      return {
        'name': 'E3',
        'employee_name': 'خالد عمر',
        'designation': 'المدير المالي',
        'department': 'الإدارة المالية - MS',
        'company': 'Match Systems',
        'cell_number': '+970 59 123 4567',
        'company_email': 'khaled@example.com',
        'date_of_joining': '2019-06-01',
      };
    case 'overtime.get_attendance_summary':
      final log = <Map<String, dynamic>>[];
      final t = DateTime.now();
      for (var d = 1; d <= 12; d++) {
        final dt = DateTime(t.year, t.month, d);
        if (dt.isAfter(t)) break;
        if (dt.weekday == DateTime.friday) continue;
        log.add({
          'date': Fmt.ymd(dt),
          'status': d == 8 ? 'On Leave' : (d == 10 ? 'Absent' : 'Present'),
          'in_time': d == 3 ? '08:21' : '07:55',
          'out_time': d % 4 == 0 ? '18:10' : '16:05',
          'working_hours': d % 4 == 0 ? 10.25 : 8.17,
          'overtime_hours': d % 4 == 0 ? 2.25 : 0,
          'late_entry_minutes': d == 3 ? 21 : 0,
          'early_exit_minutes': 0,
        });
      }
      return {
        'summary': {
          'total_days': 10, 'present': 8, 'absent': 1, 'half_day': 0,
          'on_leave': 1, 'late_entries': 1, 'early_exits': 0,
          'total_working_hours': 69.5, 'total_regular_hours': 64,
          'total_overtime_hours': 6.75, 'total_expected_hours': 64,
          'total_late_minutes': 21, 'total_early_exit_minutes': 0,
        },
        'overtime': {
          'hourly_rate': 37.5,
          'total_overtime_hours': 6.75,
          'total_overtime_amount': 253.13,
        },
        'daily_log': log,
      };
    case 'overtime.get_monthly_overtime_trend':
      return {
        'year': body['year'],
        'months': [
          for (var m = 1; m <= 12; m++)
            {'month': m, 'total_hours': m <= 11 ? (m * 7 % 12) * 1.0 : 0}
        ],
      };
    case 'notification.get_unread_count':
      return {'count': 3};
    case 'leave.get_leave_applications':
      return [
        {
          'name': 'HR-LAP-0007',
          'leave_type': 'Annual Leave',
          'status': 'Open',
          'from_date': '2026-12-20',
          'to_date': '2026-12-22',
          'total_leave_days': 3,
          'posting_date': '2026-12-10'
        },
        {
          'name': 'HR-LAP-0004',
          'leave_type': 'Annual Leave',
          'status': 'Approved',
          'from_date': '2026-12-08',
          'to_date': '2026-12-08',
          'total_leave_days': 1,
          'posting_date': '2026-12-01'
        },
      ];
    case 'expense.get_expense_claims':
      return [
        {
          'name': 'HR-EXP-0011',
          'total_claimed_amount': 145,
          'status': 'Draft',
          'approval_status': 'Draft',
          'posting_date': '2026-12-09'
        },
        {
          'name': 'HR-EXP-0009',
          'total_claimed_amount': 80,
          'status': 'Draft',
          'approval_status': 'Rejected',
          'posting_date': '2026-11-20'
        },
      ];
    case 'advance.get_employee_advances':
      return [
        {
          'name': 'HR-ADV-0002',
          'advance_amount': 1000,
          'paid_amount': 1000,
          'claimed_amount': 400,
          'return_amount': 0,
          'status': 'Paid',
          'purpose': 'تصليح سيارة',
          'posting_date': '2026-11-02'
        }
      ];
    case 'overtime.get_overtime_slips':
      return [
        {
          'name': 'OT-0003',
          'start_date': '2026-11-01',
          'end_date': '2026-11-30',
          'total_overtime_duration': 6.5,
          'docstatus': 1
        }
      ];
    case 'leave.get_leave_approval_details':
      return {'leave_approver': 'khaled@example.com', 'leave_approver_name': 'خالد عمر'};
    case 'expense.get_expense_approval_details':
      return {'expense_approver': null};
    case 'leave.get_leave_types':
      return ['Annual Leave', 'Sick Leave', 'Compensatory Off'];
    case 'leave.get_leave_balance_map':
      return {
        'Annual Leave': {'allocated_leaves': 21, 'balance_leaves': 14},
        'Sick Leave': {'allocated_leaves': 14, 'balance_leaves': 7},
        'Compensatory Off': {'allocated_leaves': 2, 'balance_leaves': 2},
      };
    case 'expense.get_expense_claim_types':
      return [
        {'name': 'Travel'},
        {'name': 'Food and Beverage'},
        {'name': 'Calls'},
      ];
    case 'salary.get_salary_slips':
      return [
        {
          'name': 'Sal Slip/HR-EMP-0142/00011',
          'start_date': '2026-11-01',
          'end_date': '2026-11-30',
          'posting_date': '2026-11-30',
          'net_pay': 4850,
          'status': 'Submitted'
        },
        {
          'name': 'Sal Slip/HR-EMP-0142/00010',
          'start_date': '2026-10-01',
          'end_date': '2026-10-31',
          'posting_date': '2026-10-31',
          'net_pay': 4610,
          'status': 'Submitted'
        },
        {
          'name': 'Sal Slip/HR-EMP-0142/00009',
          'start_date': '2026-09-01',
          'end_date': '2026-09-30',
          'posting_date': '2026-09-30',
          'net_pay': 4700,
          'status': 'Submitted'
        },
      ];
    case 'approval.get_pending_approvals':
      if (!_withApprovals) return {'leaves': [], 'expenses': [], 'count': 0};
      return {
        'leaves': [
          {
            'kind': 'leave',
            'name': 'HR-LAP-2026-00174',
            'employee': '1050',
            'employee_name': 'عبد الرحمن زيد سلامة',
            'designation': 'ممثل خدمة عملاء',
            'branch': 'الخليل',
            'leave_type': 'Annual Leave',
            'from_date': '2026-12-20',
            'to_date': '2026-12-23',
            'total_leave_days': 3,
            'description': 'مناسبة اجتماعية - عرس أخ في عمّان، والسفر يحتاج يومين',
            'balance': 14,
          },
        ],
        'expenses': [
          {
            'kind': 'expense',
            'name': 'HR-EXP-2026-00035',
            'employee': '1094',
            'employee_name': 'ليث علي صبيح',
            'designation': 'مصمم جرافيك',
            'branch': 'رام الله - المقر الرئيسي',
            'posting_date': '2026-12-12',
            'total_claimed_amount': 573,
            'currency': 'ILS',
            'items': [
              {'expense_type': 'Travel', 'description': 'وقود سيارة التوزيع', 'expense_date': '2026-11-29', 'amount': 190},
              {'expense_type': 'Office Supplies', 'description': 'قرطاسية ومستلزمات مكتبية', 'expense_date': '2026-12-12', 'amount': 383},
            ],
          },
        ],
        'count': 2,
      };
    case 'approval.decide':
      return {'name': body['name'], 'doctype': body['doctype'], 'decision': body['action'] == 'approve' ? 'Approved' : 'Rejected'};
    case 'salary.get_salary_slip':
      return {
        'name': body['name'],
        'currency': 'ILS',
        'payment_days': 20,
        'total_working_days': 21,
        'custom_total_regular_hours': 158.5,
        'custom_overtime_hours': 6.5,
        'earnings': [
          {'salary_component': 'الراتب الأساسي', 'amount': 4200},
          {'salary_component': 'بدل مواصلات', 'amount': 400},
          {'salary_component': 'عمل إضافي', 'amount': 520},
        ],
        'deductions': [
          {'salary_component': 'الضمان الاجتماعي', 'amount': 170},
          {'salary_component': 'ضريبة الدخل', 'amount': 100},
        ],
      };
    case 'doc.get_doc':
      return {
        'name': 'HR-EMP-0142',
        'employee_name': 'محمد سالم',
        'designation': 'محاسب',
        'department': 'الإدارة المالية - MS',
        'reports_to': 'HR-EMP-0007',
        'date_of_joining': '2023-03-01',
        'default_shift': 'صباحية',
        'cell_number': '+970 59 765 4321',
        'company_email': 'mohammad.salem@example.com',
        'employment_type': 'Full-time',
      };
    case 'doc.get_list':
      if (body['doctype'] == 'Attendance') {
        final t = DateTime.now();
        return [
          for (var i = 0; i < 6; i++)
            for (var d = 1; d <= 20; d++)
              {
                'attendance_date': Fmt.ymd(DateTime(t.year, t.month - i, d)),
                'status': d == 5
                    ? 'Absent'
                    : d == 9
                        ? 'On Leave'
                        : d == 14 && i.isEven
                            ? 'Half Day'
                            : 'Present',
                'late_entry': d == 3 || (d == 11 && i == 2) ? 1 : 0,
              }
        ];
      }
      return [
        {'employee_name': 'خالد عمر'}
      ];
  }
  return null;
}

bool _withApprovals = false;

final _client = MockClient((req) async {
  final method = req.url.path.split('match_hr.api.mobile.').last;
  final body = req.body.isEmpty
      ? <String, dynamic>{}
      : Map<String, dynamic>.from(jsonDecode(req.body) as Map);
  final data = _route(method, body);
  return http.Response(
      jsonEncode({
        'message': {'success': true, 'data': data}
      }),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'});
});

final _fontsDir = Platform.environment['TIMECARD_FONTS'];

/// Serves Google Fonts files from TIMECARD_FONTS/gstatic/<sha256>.ttf and loads
/// Material Icons from the SDK, so screenshots show the real type.
Future<void> _loadFonts() async {
  final tmp = Directory.systemTemp.createTempSync('timecard_fonts');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => tmp.path);
  GoogleFonts.config.httpClient = MockClient((req) async {
    final f = File('$_fontsDir/gstatic/${req.url.pathSegments.last}');
    if (!f.existsSync()) return http.Response('missing', 404);
    return http.Response.bytes(f.readAsBytesSync(), 200);
  });
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? '/home/tareq/flutter';
  final icons = File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await loader.load();
  }
}

final _shotKey = GlobalKey();

Future<void> _shot(WidgetTester tester, String name, {double ratio = 2}) async {
  final dir = Platform.environment['TIMECARD_SHOTS'];
  if (dir == null) return;
  await tester.runAsync(() async {
    final boundary =
        _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _app(Widget home, {required Locale locale, bool dark = false}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(create: (_) => _FakeAuth()),
      ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ChangeNotifierProvider(create: (_) => LocaleProvider()),
      ChangeNotifierProvider(create: (_) => LicenseProvider()),
    ],
    child: RepaintBoundary(
      key: _shotKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: home,
      ),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  if (_fontsDir == null) {
    test('time-card screens', () {}, skip: 'set TIMECARD_FONTS to run');
    return;
  }
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'locale': 'ar'});
    await _loadFonts();
  });

  Future<void> run(WidgetTester tester, String name,
      {String lang = 'ar',
      bool dark = false,
      TargetPlatform platform = TargetPlatform.iOS,
      Size size = const Size(390, 844),
      Widget home = const HomeScreen(),
      Future<void> Function(WidgetTester)? then}) async {
    SharedPreferences.setMockInitialValues({'locale': lang});
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    tester.view.padding = FakeViewPadding(
        top: platform == TargetPlatform.iOS ? 108 : 48,
        bottom: platform == TargetPlatform.iOS ? 68 : 32);
    debugDefaultTargetPlatformOverride = platform;
    try {
      await http.runWithClient(() async {
        await tester.pumpWidget(_app(home, locale: Locale(lang), dark: dark));
        await _settle(tester);
        await _shot(tester, name);
        if (then != null) await then(tester);
      }, () => _client);
    } finally {
      debugDefaultTargetPlatformOverride = null;
      tester.view.reset();
    }
  }

  Future<void> tab(WidgetTester t, String label, String shot) async {
    await t.tap(find.text(label).last);
    await _settle(t);
    await _shot(t, shot);
  }

  testWidgets('shell tabs, Arabic, iOS', (t) async {
    await run(t, 'ar-ios-1-card', then: (t) async {
      await tab(t, 'الشهر', 'ar-ios-2-month');
      await t.tap(find.bySemanticsLabel(RegExp('^3 ')).first);
      await _settle(t);
      await _shot(t, 'ar-ios-2b-month-day3');
      await tab(t, 'طلباتي', 'ar-ios-3-requests');
      await t.tap(find.text('طلب جديد'));
      await _settle(t);
      await _shot(t, 'ar-ios-3b-new-sheet');
      await t.tap(find.text('إلغاء'));
      await _settle(t);
      await tab(t, 'الراتب', 'ar-ios-4-salary');
      await tab(t, 'حسابي', 'ar-ios-5-account');
    });
  });

  testWidgets('card, Arabic, Android 360', (t) async {
    await run(t, 'ar-android-card',
        platform: TargetPlatform.android, size: const Size(360, 800));
  });

  testWidgets('card, English, Android', (t) async {
    await run(t, 'en-android-card', lang: 'en', platform: TargetPlatform.android,
        then: (t) async {
      await tab(t, 'Month', 'en-android-month');
      await tab(t, 'Requests', 'en-android-requests');
      await tab(t, 'Salary', 'en-android-salary');
    });
  });

  testWidgets('card, Arabic, dark', (t) async {
    await run(t, 'ar-dark-card', dark: true);
  });

  testWidgets('leave form', (t) async {
    await run(t, 'ar-leave-form', home: const LeaveFormScreen());
  });

  testWidgets('expense form', (t) async {
    await run(t, 'ar-expense-form', home: const ExpenseFormScreen());
  });

  testWidgets('large text 1.3x', (t) async {
    await run(t, 'ar-card-text130',
        home: Builder(
          builder: (c) => MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: const HomeScreen(),
          ),
        ));
  });

  // ── Phase 3 screens ──────────────────────────────────────────────────────
  testWidgets('login', (t) async {
    await run(t, 'p3-login', home: const LoginScreen());
  });
  testWidgets('login, dark, English', (t) async {
    await run(t, 'p3-login-en-dark', lang: 'en', dark: true, home: const LoginScreen());
  });
  testWidgets('licence activation and expired', (t) async {
    await run(t, 'p3-license', home: const LicenseActivationScreen());
    await run(t, 'p3-license-expired', home: const LicenseExpiredScreen());
  });
  testWidgets('notifications', (t) async {
    await run(t, 'p3-notifications', home: const NotificationsScreen());
  });
  testWidgets('tasks and task sheet', (t) async {
    await run(t, 'p3-tasks', home: const TasksScreen(), then: (t) async {
      await t.tap(find.text('مطابقة كشف البنك لشهر نوفمبر'));
      await _settle(t);
      await _shot(t, 'p3-tasks-sheet');
    });
  });
  testWidgets('shifts', (t) async {
    await run(t, 'p3-shifts', home: const ShiftScreen());
  });
  testWidgets('directory and employee sheet', (t) async {
    await run(t, 'p3-directory', home: const EmployeeDirectoryScreen(),
        then: (t) async {
      await t.tap(find.text('خالد عمر'));
      await _settle(t);
      await _shot(t, 'p3-directory-sheet');
    });
  });
  testWidgets('settings', (t) async {
    await run(t, 'p3-settings', home: const SettingsScreen(), then: (t) async {
      await t.drag(find.byType(ListView), const Offset(0, -900));
      await _settle(t);
      await _shot(t, 'p3-settings-2');
    });
  });
  testWidgets('advances', (t) async {
    await run(t, 'p3-advances', home: const AdvanceScreen(), then: (t) async {
      await t.tap(find.text('تصليح سيارة'));
      await _settle(t);
      await _shot(t, 'p3-advances-sheet');
    });
  });
  testWidgets('overtime, three views', (t) async {
    await run(t, 'p3-overtime', home: const OvertimeScreen(), then: (t) async {
      await t.drag(find.byType(ListView), const Offset(0, -700));
      await _settle(t);
      await _shot(t, 'p3-overtime-days');
      await t.drag(find.byType(ListView), const Offset(0, 2000));
      await _settle(t);
      await tab(t, 'السنة', 'p3-overtime-year');
      await tab(t, 'القسائم', 'p3-overtime-slips');
    });
  });
  testWidgets('overtime, English Android 360', (t) async {
    await run(t, 'p3-overtime-en', lang: 'en', platform: TargetPlatform.android,
        size: const Size(360, 800), home: const OvertimeScreen());
  });
  testWidgets('reports, three tabs', (t) async {
    await run(t, 'p3-reports', home: const ReportsScreen(), then: (t) async {
      await tab(t, 'الإجازات', 'p3-reports-leave');
      await tab(t, 'المال', 'p3-reports-money');
    });
  });
  testWidgets('reports and settings, dark', (t) async {
    await run(t, 'p3-reports-dark', dark: true, home: const ReportsScreen());
    await run(t, 'p3-settings-dark', dark: true, home: const SettingsScreen());
  });
  testWidgets('phase 3 at 1.3x text, 360', (t) async {
    Widget big(Widget w) => Builder(
          builder: (c) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: w,
          ),
        );
    const s = Size(360, 800);
    await run(t, 'p3-big-overtime', size: s, home: big(const OvertimeScreen()));
    await run(t, 'p3-big-reports', size: s, home: big(const ReportsScreen()));
    await run(t, 'p3-big-tasks', size: s, home: big(const TasksScreen()));
    await run(t, 'p3-big-login', size: s, home: big(const LoginScreen()));
  });

  testWidgets('approvals: list, leave sheet, reject flow, expense sheet', (t) async {
    _withApprovals = true;
    addTearDown(() => _withApprovals = false);
    for (final (lang, size) in [('ar', const Size(360, 780)), ('en', const Size(390, 844))]) {
      await run(t, '$lang-approvals-card', lang: lang,
          platform: TargetPlatform.android, size: size, then: (t) async {
        await tab(t, lang == 'ar' ? 'طلباتي' : 'Requests', '$lang-approvals-1-list');
        await t.tap(find.text(lang == 'ar' ? 'عبد الرحمن زيد سلامة' : 'عبد الرحمن زيد سلامة').first);
        await _settle(t);
        await _shot(t, '$lang-approvals-2-leave');
        await t.tap(find.text(lang == 'ar' ? 'رفض' : 'Reject'));
        await _settle(t);
        await _shot(t, '$lang-approvals-3-reject');
        await t.tap(find.text(lang == 'ar' ? 'تأكيد الرفض' : 'Confirm rejection'));
        await t.pump(const Duration(milliseconds: 300));
        await _shot(t, '$lang-approvals-4-stamped');
        await _settle(t);
        await t.tap(find.text('ليث علي صبيح').first);
        await _settle(t);
        await _shot(t, '$lang-approvals-5-expense');
        await t.tap(find.text(lang == 'ar' ? 'اعتماد' : 'Approve').last);
        await _settle(t);
        await tab(t, lang == 'ar' ? 'الراتب' : 'Salary', '$lang-approvals-6-salary');
      });
    }
  });

  // ── Store screenshots (raw; framed by store/tools/frame_shots.py) ──
  // STORE_SHOTS=1 for Google Play, STORE_SHOTS=ios for the App Store.
  testWidgets('store screenshots, Arabic', (t) async {
    final store = Platform.environment['STORE_SHOTS'];
    if (store == null) return;
    final ios = store == 'ios';
    final platform = ios ? TargetPlatform.iOS : TargetPlatform.android;
    final size = ios ? const Size(430, 860) : const Size(390, 780);
    Future<void> shot(String n) => _shot(t, 'store-$n', ratio: 3);
    await run(t, 'store-tmp', platform: platform,
        size: size, then: (t) async {
      await shot('1-card');
      await t.tap(find.text('الشهر').last);
      await _settle(t);
      await t.tap(find.bySemanticsLabel(RegExp('^3 ')).first);
      await _settle(t);
      await shot('2-month');
      await t.tap(find.text('طلباتي').last);
      await _settle(t);
      await shot('3-requests');
      await t.tap(find.text('الراتب').last);
      await _settle(t);
      await shot('5-salary');
    });
    await run(t, 'store-tmp', platform: platform,
        size: size, home: const LeaveFormScreen(),
        then: (t) async {
      await t.tap(find.text('إجازة سنوية').first);
      await _settle(t);
      await shot('4-leave');
    });
    await run(t, 'store-tmp', platform: platform,
        size: size, home: const OvertimeScreen(),
        then: (t) async => shot('6-overtime'));
  });
}
