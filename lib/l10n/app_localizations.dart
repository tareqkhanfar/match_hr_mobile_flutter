import 'package:flutter/material.dart';
import 'timecard_strings.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  bool get isArabic => locale.languageCode == 'ar';

  static final Map<String, Map<String, String>> _s = {
    'en': {
      // App
      'appName': 'Match HR',
      'appTagline': 'Employee Portal',
      'poweredBy': 'Powered by Match Systems',
      'language': 'العربية',
      // Auth
      'signIn': 'Sign In',
      'signInDescription': 'Sign in to your employee account',
      'connectSignIn': 'Sign In',
      'username': 'Email / Username',
      'password': 'Password',
      'apiKey': 'API Key',
      'apiSecret': 'API Secret',
      'passwordAuth': 'Password',
      'apiKeyAuth': 'API Keys',
      'loginFailed': 'Login failed',
      // Common
      'cancel': 'Cancel',
      'submit': 'Submit',
      'close': 'Close',
      'error': 'Error',
      'required': 'Required',
      'fillRequired': 'Please fill all required fields',
      'logout': 'Logout',
      'areYouSure': 'Are you sure you want to logout?',
      'noData': 'No data available',
      // Bottom Nav
      'home': 'Home',
      'attendance': 'Attendance',
      'leaves': 'Leaves',
      'tasks': 'Tasks',
      'profile': 'Profile',
      // Greetings
      'goodMorning': 'Good Morning',
      'goodAfternoon': 'Good Afternoon',
      'goodEvening': 'Good Evening',
      // Dashboard
      'quickActions': 'Quick Actions',
      'checkIn': 'Check In',
      'applyLeave': 'Apply Leave',
      'expenses': 'Expenses',
      'salary': 'Salary',
      'thisMonth': 'This Month',
      'present': 'Present',
      'absent': 'Absent',
      'pendingLeaves': 'Pending Leaves',
      'draftExpenses': 'Draft Expenses',
      'recentUpdates': 'Recent Updates',
      'seeAll': 'See All',
      'noRecentNotifications': 'No recent notifications',
      'attendanceBreakdown': 'Attendance Breakdown',
      'onLeave': 'On Leave',
      'reportsAnalytics': 'Reports & Analytics',
      'reports': 'Reports',
      'thisMonthSummary': 'This Month Summary',
      'leaveBalance': 'Leave Balance',
      'leaveBalanceChart': 'Leave Balance Chart',
      'salaryTrend': 'Salary Trend',
      'recentExpenses': 'Recent Expenses',
      'financial': 'Financial',
      // Attendance
      'today': 'Today',
      'notMarked': 'Not Marked',
      'checkInBtn': 'Check In',
      'checkOutBtn': 'Check Out',
      'checkedInSuccess': 'Checked In successfully!',
      'checkedOutSuccess': 'Checked Out successfully!',
      // Location / GPS
      'gettingLocation': 'Getting your location…',
      'locationRequired': 'Location is required to check in/out. Please enable GPS and grant location permission.',
      'locationServiceDisabled': 'Location services are off. Please turn on GPS to check in/out.',
      'locationPermissionDenied': 'Location permission denied. Please allow location access to check in/out.',
      'locationPermissionDeniedForever': 'Location permission is blocked. Please enable it from app settings.',
      'locationTimeout': 'Could not get your location. Please try again in an open area.',
      'openSettings': 'Open Settings',
      'viewOnMap': 'View on map',
      'location': 'Location',
      'tooSoonCheckin': 'Please wait at least 1 minute between check-in and check-out.',
      'noRecords': 'No Records',
      'attendanceRecordsHere': 'Attendance records will appear here',
      // Leave
      'leaveManagement': 'Leave Management',
      'myLeaves': 'My Leaves',
      'balance': 'Balance',
      'applyForLeave': 'Apply for Leave',
      'leaveType': 'Leave Type',
      'fromDate': 'From Date',
      'toDate': 'To Date',
      'halfDay': 'Half Day',
      'reason': 'Reason',
      'submitApplication': 'Submit Application',
      'applyLeaveBtn': 'Apply Leave',
      'leaveSubmitted': 'Leave submitted!',
      'noLeaveApplications': 'No Leave Applications',
      'applyUsingButton': 'Apply using the button below',
      'noAllocations': 'No Allocations',
      'leaveBalanceHere': 'Leave balance will appear here',
      'allocated': 'Allocated',
      'used': 'Used',
      'remaining': 'Remaining',
      'days': 'day(s)',
      // Expense
      'expenseClaims': 'Expense Claims',
      'newClaim': 'New Claim',
      'newExpenseClaim': 'New Expense Claim',
      'expenseType': 'Expense Type',
      'amount': 'Amount',
      'expenseDate': 'Expense Date',
      'description': 'Description',
      'submitExpense': 'Submit Expense',
      'expenseCreated': 'Expense created!',
      'noExpenses': 'No Expenses',
      'createFirstExpense': 'Create your first expense claim',
      'claimedAmount': 'Claimed Amount',
      // Salary
      'salarySlips': 'Salary Slips',
      'salarySlipDetails': 'Salary Slip Details',
      'netPay': 'Net Pay',
      'earnings': 'Earnings',
      'deductions': 'Deductions',
      'totalEarnings': 'Total Earnings',
      'totalDeductions': 'Total Deductions',
      'grossPay': 'Gross',
      'totalWorkingDays': 'Working Days',
      'paymentDays': 'Payment Days',
      'absentDays': 'Absent Days',
      'salaryPeriod': 'Salary Period',
      'noSalarySlips': 'No Salary Slips',
      'salarySlipsHere': 'Your salary slips will appear here',
      // Tasks
      'myTasks': 'My Tasks',
      'all': 'All',
      'project': 'Project',
      'priority': 'Priority',
      'dueDate': 'Due Date',
      'updateStatus': 'Update Status',
      'noTasks': 'No Tasks',
      'tasksAssignedHere': 'Tasks assigned to you will appear here',
      // Profile
      'myProfile': 'My Profile',
      'employeeId': 'Employee ID',
      'email': 'Email',
      'phone': 'Phone',
      'company': 'Company',
      'dateOfJoining': 'Date of Joining',
      'employmentType': 'Employment Type',
      'reportsTo': 'Reports To',
      'submitAndTrack': 'Submit & track',
      'viewPayroll': 'View payroll',
      'signOut': 'Sign out',
      // Notifications
      'notifications': 'Notifications',
      'noNotifications': 'No Notifications',
      'allCaughtUp': "You're all caught up!",
      'notification': 'Notification',
      // Leave Types
      'casualLeave': 'Casual Leave',
      'sickLeave': 'Sick Leave',
      'earnedLeave': 'Earned Leave',
      'leaveWithoutPay': 'Leave Without Pay',
      'compensatoryOff': 'Compensatory Off',
      'privilegeLeave': 'Privilege Leave',
      // Expense Types
      'travel': 'Travel',
      'foodAndBeverage': 'Food and Beverage',
      'calls': 'Calls',
      'medical': 'Medical',
      'miscellaneous': 'Miscellaneous',
      'officeSupplies': 'Office Supplies',
      'transportation': 'Transportation',
      // Task / Status
      'statusOpen': 'Open',
      'statusWorking': 'Working',
      'statusPendingReview': 'Pending Review',
      'statusOverdue': 'Overdue',
      'statusCompleted': 'Completed',
      'statusCancelled': 'Cancelled',
      'statusDraft': 'Draft',
      'statusPending': 'Pending',
      'statusApproved': 'Approved',
      'statusRejected': 'Rejected',
      'statusPresent': 'Present',
      'statusAbsent': 'Absent',
      'statusSubmitted': 'Submitted',
      // Shifts
      'shifts': 'Shifts',
      'myShifts': 'My Shifts',
      'currentShift': 'Current Shift',
      'shiftSchedule': 'Shift Schedule',
      'noShifts': 'No Shifts Assigned',
      'shiftsWillAppear': 'Your shift assignments will appear here',
      'shiftType': 'Shift Type',
      'startTime': 'Start Time',
      'endTime': 'End Time',
      'startDate': 'Start Date',
      'endDate': 'End Date',
      // Employee Directory
      'employeeDirectory': 'Employee Directory',
      'searchEmployees': 'Search employees...',
      'allEmployees': 'All Employees',
      'noEmployeesFound': 'No Employees Found',
      // Employee Advance
      'advances': 'Advances',
      'employeeAdvances': 'Employee Advances',
      'advanceAmount': 'Advance Amount',
      'paidAmount': 'Paid Amount',
      'purpose': 'Purpose',
      'returnAmount': 'Return Amount',
      'noAdvances': 'No Advances',
      'advancesWillAppear': 'Your advances will appear here',
      // Checkin
      'checkinLogs': 'Checkin Logs',
      'workingHours': 'Working Hours',
      'lateEntry': 'Late Entry',
      'earlyExit': 'Early Exit',
      'shift': 'Shift',
      'workFromHome': 'Work From Home',
      // NFC
      'nfcCheckIn': 'NFC Check In',
      'nfcCheckOut': 'NFC Check Out',
      'nfcHoldDevice': 'Hold your device near the NFC tag to check in',
      // Overtime screen
      'overtime': 'Overtime & Attendance',
      'otOverview': 'Overview',
      'otDailyLog': 'Daily Log',
      'otTrend': 'Trend',
      'otHrs': 'hrs OT',
      'otAttendanceBreakdown': 'Attendance Breakdown',
      'otHoursBreakdown': 'Hours Breakdown',
      'otSummary': 'Overtime Summary',
      'otPunctuality': 'Punctuality',
      'otOnTimeRate': 'On-time rate',
      'otMonthlyTrend': 'Monthly Overtime Trend',
      'otHoursPerMonth': 'Overtime hours per month',
      'otSlips': 'Overtime Slips',
      'otHours': 'OT Hours',
      'otHourlyRate': 'Hourly Rate',
      'otAmount': 'OT Amount',
      'otWorking': 'Working',
      'otRegular': 'Regular',
      'otOvertime': 'Overtime',
      'otExpected': 'Expected',
      'totalDays': 'Total Days',
      'late': 'late',
      'early': 'early',
      'otAttendanceRate': 'Att. Rate',
      // Holidays
      'holidays': 'Holidays',
      'holidayCalendar': 'Holiday Calendar',
      'weeklyOff': 'Weekly Off',
      // Notifications
      'markAllRead': 'Mark All Read',
      'unread': 'Unread',
      // General
      'currency': 'JOD',
      'noEmployeeLinked': 'No employee profile linked to this account',
      'active': 'Active',
      'inactive': 'Inactive',
      'approved': 'Approved',
      'rejected': 'Rejected',
      'unpaid': 'Unpaid',
      'paid': 'Paid',
      'claimed': 'Claimed',
      'returned': 'Returned',
      'submitted': 'Submitted',
      'more': 'More',
      // Time
      'justNow': 'Just now',
      'minutesAgo': 'm ago',
      'hoursAgo': 'h ago',
      'daysAgo': 'd ago',
      // Settings
      'settings': 'Settings',
      'settingsSections': 'Sections & Permissions',
      'settingsSectionsNote': 'Hidden sections are removed from shortcuts, nav tabs, and the whole app',
      'settingsSectionBoth': 'Hides shortcut + nav tab',
      'settingsAppearance': 'App Appearance',
      'settingsCompact': 'Compact Mode',
      'settingsCompactSub': 'Reduce spacing for more content',
      'settingsQuickActions': 'Quick Actions',
      'settingsQuickActionsNote': 'Choose which quick action tiles appear on the home dashboard',
      'settingsNavTabs': 'Navigation Tabs',
      'settingsNavTabsNote': 'Choose which tabs appear in the bottom navigation bar',
      'settingsDashboard': 'Dashboard Widgets',
      'settingsDashStats': 'Statistics Cards',
      'settingsDashChart': 'Attendance Chart',
      'settingsDashQuickActs': 'Quick Actions Grid',
      'settingsDashNotifs': 'Recent Notifications',
      'settingsAttendance': 'Attendance Settings',
      'settingsShowHours': 'Show Working Hours',
      'settingsShowHoursSub': 'Display working hours in attendance list',
      'settingsShowBadges': 'Show Late / Early Badges',
      'settingsShowBadgesSub': 'Show badges for late entry and early exit',
      'settingsConfirmCheckin': 'Confirm Before Check-in',
      'settingsConfirmCheckinSub': 'Ask for confirmation before registering check-in',
      'settingsDefaultTab': 'Default Landing Tab',
      'settingsReset': 'Reset',
      'settingsResetAll': 'Reset All Settings',
      'settingsResetAllSub': 'Restore all settings to default values',
      'settingsResetConfirm': 'This will reset all settings to their defaults. Continue?',
      'settingsResetDone': 'All settings have been reset',
      'settingsVersion': 'Version',
      // License
      'licenseActivation': 'License Activation',
      'licenseEnterCode': 'Enter License Code',
      'licenseEnterCodeSub': 'Enter the code provided by your company',
      'licenseActivateBtn': 'Activate License',
      'licenseContactSupport': 'Contact your system administrator if you don\'t have a license code',
      'licenseExpiredTitle': 'License Expired',
      'licenseExpiredMsg': 'Your license is no longer valid. Please contact your system administrator to renew or get a new license.',
      'licenseRetry': 'Retry Validation',
      'licenseEnterNew': 'Enter New License Code',
      'licenseInfo': 'License',
      'licenseActive': 'License Active',
      'licenseValidTo': 'Valid to',
      'licenseDeactivate': 'Deactivate License',
      'licenseDeactivateSub': 'Release this device to use the license elsewhere',
      'licenseDeactivateConfirm': 'This will deactivate the license on this device. You can re-activate it later with the same code. Continue?',
      'licenseErrChecksum': 'Typo detected — please re-check the code',
      'licenseErrBadFormat': 'Invalid code format',
      'licenseErrInvalidCode': 'License code not found',
      'licenseErrAppMismatch': 'This code is for a different app',
      'licenseErrDeviceLimit': 'License already active on another device',
      'licenseErrInvalid': 'License is invalid or suspended',
      'licenseErrNetwork': 'Cannot reach license server',
      'licenseGraceBanner': 'License expires soon — contact support',
    },
    'ar': {
      // App
      'appName': 'ماتش HR',
      'appTagline': 'بوابة الموظفين',
      'poweredBy': 'مدعوم بواسطة ماتش سيستمز',
      'language': 'English',
      // Auth
      'signIn': 'تسجيل الدخول',
      'signInDescription': 'سجّل دخولك إلى حسابك',
      'connectSignIn': 'تسجيل الدخول',
      'username': 'البريد الإلكتروني / اسم المستخدم',
      'password': 'كلمة المرور',
      'apiKey': 'مفتاح API',
      'apiSecret': 'سر API',
      'passwordAuth': 'بكلمة المرور',
      'apiKeyAuth': 'مفاتيح API',
      'loginFailed': 'فشل تسجيل الدخول',
      // Common
      'cancel': 'إلغاء',
      'submit': 'إرسال',
      'close': 'إغلاق',
      'error': 'خطأ',
      'required': 'مطلوب',
      'fillRequired': 'يرجى ملء جميع الحقول المطلوبة',
      'logout': 'تسجيل الخروج',
      'areYouSure': 'هل أنت متأكد من تسجيل الخروج؟',
      'noData': 'لا توجد بيانات',
      // Bottom Nav
      'home': 'الرئيسية',
      'attendance': 'الحضور',
      'leaves': 'الإجازات',
      'tasks': 'المهام',
      'profile': 'الملف',
      // Greetings
      'goodMorning': 'صباح الخير',
      'goodAfternoon': 'مساء الخير',
      'goodEvening': 'مساء النور',
      // Dashboard
      'quickActions': 'إجراءات سريعة',
      'checkIn': 'تسجيل الحضور',
      'applyLeave': 'طلب إجازة',
      'expenses': 'المصروفات',
      'salary': 'الراتب',
      'thisMonth': 'هذا الشهر',
      'present': 'حاضر',
      'absent': 'غائب',
      'pendingLeaves': 'إجازات معلقة',
      'draftExpenses': 'مصروفات مسودة',
      'recentUpdates': 'آخر التحديثات',
      'seeAll': 'عرض الكل',
      'noRecentNotifications': 'لا توجد إشعارات حديثة',
      'attendanceBreakdown': 'ملخص الحضور',
      'onLeave': 'في إجازة',
      'reportsAnalytics': 'التقارير والتحليلات',
      'reports': 'التقارير',
      'thisMonthSummary': 'ملخص الشهر الحالي',
      'leaveBalance': 'رصيد الإجازات',
      'leaveBalanceChart': 'مخطط رصيد الإجازات',
      'salaryTrend': 'اتجاه الراتب',
      'recentExpenses': 'المصروفات الأخيرة',
      'financial': 'المالية',
      // Attendance
      'today': 'اليوم',
      'notMarked': 'غير مسجل',
      'checkInBtn': 'تسجيل دخول',
      'checkOutBtn': 'تسجيل خروج',
      'checkedInSuccess': 'تم تسجيل الدخول بنجاح!',
      'checkedOutSuccess': 'تم تسجيل الخروج بنجاح!',
      // Location / GPS
      'gettingLocation': 'جارٍ تحديد موقعك…',
      'locationRequired': 'الموقع مطلوب لتسجيل الدخول/الخروج. يرجى تفعيل نظام تحديد المواقع ومنح إذن الوصول للموقع.',
      'locationServiceDisabled': 'خدمة الموقع متوقفة. يرجى تشغيل نظام تحديد المواقع (GPS) لتسجيل الدخول/الخروج.',
      'locationPermissionDenied': 'تم رفض إذن الموقع. يرجى السماح بالوصول إلى الموقع لتسجيل الدخول/الخروج.',
      'locationPermissionDeniedForever': 'إذن الموقع محظور. يرجى تفعيله من إعدادات التطبيق.',
      'locationTimeout': 'تعذّر تحديد موقعك. يرجى المحاولة مرة أخرى في مكان مفتوح.',
      'openSettings': 'فتح الإعدادات',
      'viewOnMap': 'عرض على الخريطة',
      'location': 'الموقع',
      'tooSoonCheckin': 'يرجى الانتظار دقيقة واحدة على الأقل بين تسجيل الدخول والخروج.',
      'noRecords': 'لا توجد سجلات',
      'attendanceRecordsHere': 'ستظهر سجلات الحضور هنا',
      // Leave
      'leaveManagement': 'إدارة الإجازات',
      'myLeaves': 'إجازاتي',
      'balance': 'الرصيد',
      'applyForLeave': 'طلب إجازة',
      'leaveType': 'نوع الإجازة',
      'fromDate': 'من تاريخ',
      'toDate': 'إلى تاريخ',
      'halfDay': 'نصف يوم',
      'reason': 'السبب',
      'submitApplication': 'تقديم الطلب',
      'applyLeaveBtn': 'طلب إجازة',
      'leaveSubmitted': 'تم تقديم طلب الإجازة!',
      'noLeaveApplications': 'لا توجد طلبات إجازة',
      'applyUsingButton': 'قدم طلبك باستخدام الزر أدناه',
      'noAllocations': 'لا توجد مخصصات',
      'leaveBalanceHere': 'سيظهر رصيد الإجازات هنا',
      'allocated': 'المخصص',
      'used': 'المستخدم',
      'remaining': 'المتبقي',
      'days': 'يوم',
      // Expense
      'expenseClaims': 'مطالبات المصروفات',
      'newClaim': 'مطالبة جديدة',
      'newExpenseClaim': 'مطالبة مصروف جديدة',
      'expenseType': 'نوع المصروف',
      'amount': 'المبلغ',
      'expenseDate': 'تاريخ المصروف',
      'description': 'الوصف',
      'submitExpense': 'تقديم المصروف',
      'expenseCreated': 'تم إنشاء المصروف!',
      'noExpenses': 'لا توجد مصروفات',
      'createFirstExpense': 'أنشئ أول مطالبة مصروف',
      'claimedAmount': 'المبلغ المطالب به',
      // Salary
      'salarySlips': 'قسائم الراتب',
      'salarySlipDetails': 'تفاصيل قسيمة الراتب',
      'netPay': 'صافي الراتب',
      'earnings': 'المكاسب',
      'deductions': 'الخصومات',
      'totalEarnings': 'إجمالي المكاسب',
      'totalDeductions': 'إجمالي الخصومات',
      'grossPay': 'الإجمالي',
      'totalWorkingDays': 'أيام العمل',
      'paymentDays': 'أيام الدفع',
      'absentDays': 'أيام الغياب',
      'salaryPeriod': 'تاريخ الراتب',
      'noSalarySlips': 'لا توجد قسائم راتب',
      'salarySlipsHere': 'ستظهر قسائم راتبك هنا',
      // Tasks
      'myTasks': 'مهامي',
      'all': 'الكل',
      'project': 'المشروع',
      'priority': 'الأولوية',
      'dueDate': 'تاريخ الاستحقاق',
      'updateStatus': 'تحديث الحالة',
      'noTasks': 'لا توجد مهام',
      'tasksAssignedHere': 'المهام المعينة لك ستظهر هنا',
      // Profile
      'myProfile': 'ملفي الشخصي',
      'employeeId': 'رقم الموظف',
      'email': 'البريد الإلكتروني',
      'phone': 'الهاتف',
      'company': 'الشركة',
      'dateOfJoining': 'تاريخ الالتحاق',
      'employmentType': 'نوع التوظيف',
      'reportsTo': 'يرفع إلى',
      'submitAndTrack': 'تقديم وتتبع',
      'viewPayroll': 'عرض الرواتب',
      'signOut': 'تسجيل الخروج',
      // Notifications
      'notifications': 'الإشعارات',
      'noNotifications': 'لا توجد إشعارات',
      'allCaughtUp': 'أنت محدث تماماً!',
      'notification': 'إشعار',
      // Leave Types
      'casualLeave': 'إجازة عادية',
      'sickLeave': 'إجازة مرضية',
      'earnedLeave': 'إجازة مكتسبة',
      'leaveWithoutPay': 'إجازة بدون راتب',
      'compensatoryOff': 'إجازة تعويضية',
      'privilegeLeave': 'إجازة خاصة',
      // Expense Types
      'travel': 'سفر',
      'foodAndBeverage': 'طعام وشراب',
      'calls': 'مكالمات',
      'medical': 'طبي',
      'miscellaneous': 'متنوع',
      'officeSupplies': 'مستلزمات مكتبية',
      'transportation': 'نقل',
      // Task / Status
      'statusOpen': 'مفتوح',
      'statusWorking': 'قيد العمل',
      'statusPendingReview': 'قيد المراجعة',
      'statusOverdue': 'متأخر',
      'statusCompleted': 'مكتمل',
      'statusCancelled': 'ملغى',
      'statusDraft': 'مسودة',
      'statusPending': 'معلق',
      'statusApproved': 'موافق عليه',
      'statusRejected': 'مرفوض',
      'statusPresent': 'حاضر',
      'statusAbsent': 'غائب',
      'statusSubmitted': 'مقدم',
      // Shifts
      'shifts': 'الورديات',
      'myShifts': 'وردياتي',
      'currentShift': 'الوردية الحالية',
      'shiftSchedule': 'جدول الورديات',
      'noShifts': 'لا يوجد ورديات',
      'shiftsWillAppear': 'ستظهر ورديات العمل الخاصة بك هنا',
      'shiftType': 'نوع الوردية',
      'startTime': 'وقت البدء',
      'endTime': 'وقت الانتهاء',
      'startDate': 'تاريخ البدء',
      'endDate': 'تاريخ الانتهاء',
      // Employee Directory
      'employeeDirectory': 'دليل الموظفين',
      'searchEmployees': 'البحث عن موظفين...',
      'allEmployees': 'جميع الموظفين',
      'noEmployeesFound': 'لم يتم العثور على موظفين',
      // Employee Advance
      'advances': 'السلف',
      'employeeAdvances': 'سلف الموظفين',
      'advanceAmount': 'مبلغ السلفة',
      'paidAmount': 'المبلغ المدفوع',
      'purpose': 'الغرض',
      'returnAmount': 'المبلغ المسترجع',
      'noAdvances': 'لا يوجد سلف',
      'advancesWillAppear': 'ستظهر السلف الخاصة بك هنا',
      // Checkin
      'checkinLogs': 'سجلات الحضور',
      'workingHours': 'ساعات العمل',
      'lateEntry': 'دخول متأخر',
      'earlyExit': 'خروج مبكر',
      'shift': 'الوردية',
      'workFromHome': 'عمل من المنزل',
      // NFC
      'nfcCheckIn': 'تسجيل دخول NFC',
      'nfcCheckOut': 'تسجيل خروج NFC',
      'nfcHoldDevice': 'قرّب هاتفك من بطاقة NFC لتسجيل الحضور',
      // Overtime screen
      'overtime': 'الوقت الإضافي والحضور',
      'otOverview': 'نظرة عامة',
      'otDailyLog': 'السجل اليومي',
      'otTrend': 'الاتجاه',
      'otHrs': 'س إضافية',
      'otAttendanceBreakdown': 'تفاصيل الحضور',
      'otHoursBreakdown': 'تفاصيل الساعات',
      'otSummary': 'ملخص الوقت الإضافي',
      'otPunctuality': 'الانضباط',
      'otOnTimeRate': 'نسبة الالتزام',
      'otMonthlyTrend': 'اتجاه الوقت الإضافي الشهري',
      'otHoursPerMonth': 'ساعات الوقت الإضافي شهرياً',
      'otSlips': 'قسائم الوقت الإضافي',
      'otHours': 'ساعات إضافية',
      'otHourlyRate': 'الأجر بالساعة',
      'otAmount': 'مبلغ الوقت الإضافي',
      'otWorking': 'إجمالي العمل',
      'otRegular': 'العادية',
      'otOvertime': 'الإضافية',
      'otExpected': 'المتوقعة',
      'totalDays': 'إجمالي الأيام',
      'late': 'تأخير',
      'early': 'مبكر',
      'otAttendanceRate': 'نسبة الحضور',
      // Holidays
      'holidays': 'العطل',
      'holidayCalendar': 'تقويم العطل',
      'weeklyOff': 'عطلة أسبوعية',
      // Notifications
      'markAllRead': 'تحديد الكل كمقروء',
      'unread': 'غير مقروءة',
      // General
      'currency': 'د.أ',
      'noEmployeeLinked': 'لا يوجد ملف موظف مرتبط بهذا الحساب',
      'active': 'نشط',
      'inactive': 'غير نشط',
      'approved': 'تمت الموافقة',
      'rejected': 'مرفوض',
      'unpaid': 'غير مدفوع',
      'paid': 'مدفوع',
      'claimed': 'مطالب به',
      'returned': 'مسترجع',
      'submitted': 'مقدم',
      'more': 'المزيد',
      // Time
      'justNow': 'الآن',
      'minutesAgo': 'د مضت',
      'hoursAgo': 'س مضت',
      'daysAgo': 'ي مضت',
      // Settings
      'settings': 'الإعدادات',
      'settingsSections': 'الأقسام والصلاحيات',
      'settingsSectionsNote': 'الأقسام المخفية تُزال من الاختصارات وشريط التنقل وكامل التطبيق',
      'settingsSectionBoth': 'يخفي الاختصار + تبويب التنقل',
      'settingsAppearance': 'مظهر التطبيق',
      'settingsCompact': 'الوضع المدمج',
      'settingsCompactSub': 'تقليل المسافات لعرض محتوى أكثر',
      'settingsQuickActions': 'الإجراءات السريعة',
      'settingsQuickActionsNote': 'اختر الإجراءات السريعة التي تظهر في لوحة التحكم',
      'settingsNavTabs': 'تبويبات التنقل',
      'settingsNavTabsNote': 'اختر التبويبات التي تظهر في شريط التنقل السفلي',
      'settingsDashboard': 'عناصر لوحة التحكم',
      'settingsDashStats': 'بطاقات الإحصاءات',
      'settingsDashChart': 'مخطط الحضور',
      'settingsDashQuickActs': 'شبكة الإجراءات السريعة',
      'settingsDashNotifs': 'الإشعارات الأخيرة',
      'settingsAttendance': 'إعدادات الحضور',
      'settingsShowHours': 'عرض ساعات العمل',
      'settingsShowHoursSub': 'عرض ساعات العمل في قائمة الحضور',
      'settingsShowBadges': 'عرض شارات التأخير والمغادرة المبكرة',
      'settingsShowBadgesSub': 'عرض شارات للدخول المتأخر والخروج المبكر',
      'settingsConfirmCheckin': 'تأكيد قبل تسجيل الحضور',
      'settingsConfirmCheckinSub': 'طلب التأكيد قبل تسجيل الحضور',
      'settingsDefaultTab': 'التبويب الافتراضي عند الفتح',
      'settingsReset': 'إعادة تعيين',
      'settingsResetAll': 'إعادة تعيين جميع الإعدادات',
      'settingsResetAllSub': 'استعادة جميع الإعدادات إلى القيم الافتراضية',
      'settingsResetConfirm': 'سيؤدي هذا إلى إعادة تعيين جميع الإعدادات. هل تريد المتابعة؟',
      'settingsResetDone': 'تمت إعادة تعيين جميع الإعدادات',
      'settingsVersion': 'الإصدار',
      // License
      'licenseActivation': 'تفعيل الرخصة',
      'licenseEnterCode': 'أدخل رمز الرخصة',
      'licenseEnterCodeSub': 'أدخل الرمز المقدم من شركتك',
      'licenseActivateBtn': 'تفعيل الرخصة',
      'licenseContactSupport': 'تواصل مع مسؤول النظام إذا لم يكن لديك رمز رخصة',
      'licenseExpiredTitle': 'الرخصة منتهية',
      'licenseExpiredMsg': 'رخصتك لم تعد صالحة. يرجى التواصل مع مسؤول النظام لتجديدها أو الحصول على رخصة جديدة.',
      'licenseRetry': 'إعادة التحقق',
      'licenseEnterNew': 'إدخال رمز رخصة جديد',
      'licenseInfo': 'الرخصة',
      'licenseActive': 'الرخصة فعالة',
      'licenseValidTo': 'صالحة حتى',
      'licenseDeactivate': 'إلغاء تفعيل الرخصة',
      'licenseDeactivateSub': 'تحرير هذا الجهاز لاستخدام الرخصة على جهاز آخر',
      'licenseDeactivateConfirm': 'سيؤدي هذا إلى إلغاء تفعيل الرخصة على هذا الجهاز. يمكنك إعادة تفعيلها لاحقاً بنفس الرمز. هل تريد المتابعة؟',
      'licenseErrChecksum': 'خطأ إملائي — يرجى التحقق من الرمز',
      'licenseErrBadFormat': 'صيغة الرمز غير صالحة',
      'licenseErrInvalidCode': 'رمز الرخصة غير موجود',
      'licenseErrAppMismatch': 'هذا الرمز لتطبيق مختلف',
      'licenseErrDeviceLimit': 'الرخصة مفعلة على جهاز آخر',
      'licenseErrInvalid': 'الرخصة غير صالحة أو معلقة',
      'licenseErrNetwork': 'تعذر الاتصال بخادم الرخص',
      'licenseGraceBanner': 'الرخصة تنتهي قريباً — تواصل مع الدعم',
    },
  };

  String t(String key) {
    final lang = locale.languageCode;
    return timecardStrings[lang]?[key] ??
        _s[lang]?[key] ??
        timecardStrings['en']?[key] ??
        _s['en']![key] ??
        key;
  }

  /// [t] with {placeholder} substitution.
  String tf(String key, Map<String, Object?> args) {
    var s = t(key);
    args.forEach((k, v) => s = s.replaceAll('{$k}', '${v ?? ''}'));
    return s;
  }

  String monthName(int m) => (isArabic ? tcMonthsAr : tcMonthsEn)[m - 1];
  String monthYear(DateTime d) => '${monthName(d.month)} ${d.year}';
  String weekday(DateTime d) => (isArabic ? tcWeekdaysAr : tcWeekdaysEn)[d.weekday];
  String weekdayShort(int weekday) =>
      (isArabic ? tcWeekdaysShortAr : tcWeekdaysShortEn)[weekday];

  /// "20 December" / "20 ديسمبر"; with [year] adds the year.
  String dayMonth(DateTime d, {bool year = false}) =>
      '${d.day} ${monthName(d.month)}${year ? ' ${d.year}' : ''}';

  // Localized leave types (display only — API uses English keys)
  static const List<String> _leaveTypeKeys = [
    'Casual Leave', 'Sick Leave', 'Earned Leave',
    'Leave Without Pay', 'Compensatory Off', 'Privilege Leave',
    'Annual Leave',
  ];
  static const List<String> _leaveTypeL10nKeys = [
    'casualLeave', 'sickLeave', 'earnedLeave',
    'leaveWithoutPay', 'compensatoryOff', 'privilegeLeave',
    'tc.annualLeave',
  ];
  Map<String, String> get leaveTypeLabels {
    return {for (var i = 0; i < _leaveTypeKeys.length; i++) _leaveTypeKeys[i]: t(_leaveTypeL10nKeys[i])};
  }

  // Localized expense types
  static const List<String> _expenseTypeKeys = [
    'Travel', 'Food and Beverage', 'Calls', 'Medical',
    'Miscellaneous', 'Office Supplies', 'Transportation',
  ];
  static const List<String> _expenseTypeL10nKeys = [
    'travel', 'foodAndBeverage', 'calls', 'medical',
    'miscellaneous', 'officeSupplies', 'transportation',
  ];
  Map<String, String> get expenseTypeLabels {
    return {for (var i = 0; i < _expenseTypeKeys.length; i++) _expenseTypeKeys[i]: t(_expenseTypeL10nKeys[i])};
  }

  // Localized task statuses (display only)
  static const List<String> _taskStatusKeys = [
    'Open', 'Working', 'Pending Review', 'Overdue', 'Completed', 'Cancelled',
  ];
  static const List<String> _taskStatusL10nKeys = [
    'statusOpen', 'statusWorking', 'statusPendingReview',
    'statusOverdue', 'statusCompleted', 'statusCancelled',
  ];
  Map<String, String> get taskStatusLabels {
    return {for (var i = 0; i < _taskStatusKeys.length; i++) _taskStatusKeys[i]: t(_taskStatusL10nKeys[i])};
  }

  String localizeStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'open': return t('statusOpen');
      case 'working': return t('statusWorking');
      case 'pending review': return t('statusPendingReview');
      case 'overdue': return t('statusOverdue');
      case 'completed': return t('statusCompleted');
      case 'cancelled': return t('statusCancelled');
      case 'draft': return t('statusDraft');
      case 'pending': case 'pending approval': return t('statusPending');
      case 'approved': return t('statusApproved');
      case 'rejected': return t('statusRejected');
      case 'present': return t('statusPresent');
      case 'absent': return t('statusAbsent');
      case 'on leave': return t('onLeave');
      case 'submitted': return t('submitted');
      case 'work from home': return t('workFromHome');
      case 'unpaid': return t('unpaid');
      case 'paid': return t('paid');
      case 'claimed': return t('claimed');
      case 'returned': return t('returned');
      case 'active': return t('active');
      case 'inactive': return t('inactive');
      default: return status ?? '';
    }
  }

  String timeAgo(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final diff = DateTime.now().difference(DateTime.parse(dateStr));
      if (diff.inDays > 30) {
        final date = DateTime.parse(dateStr);
        final months = isArabic
            ? ['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر']
            : ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
        return '${date.day} ${months[date.month - 1]} ${date.year}';
      }
      if (diff.inDays > 0) return isArabic ? '${diff.inDays} ${t("daysAgo")}' : '${diff.inDays}${t("daysAgo")}';
      if (diff.inHours > 0) return isArabic ? '${diff.inHours} ${t("hoursAgo")}' : '${diff.inHours}${t("hoursAgo")}';
      if (diff.inMinutes > 0) return isArabic ? '${diff.inMinutes} ${t("minutesAgo")}' : '${diff.inMinutes}${t("minutesAgo")}';
      return t('justNow');
    } catch (e) { return dateStr; }
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
