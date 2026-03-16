import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// =============================================================================
// ERPNext API Service — Singleton
// Connects to ERPNext 15 + HRMS module
// Base URL: https://volttest.matchprosys.com (static)
// Auth: session cookie (username/password) OR token (api_key:api_secret)
// =============================================================================

class ErpNextApiService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  static final ErpNextApiService _instance = ErpNextApiService._internal();
  factory ErpNextApiService() => _instance;
  ErpNextApiService._internal();

  static const String _baseUrl = 'https://volttest.matchprosys.com';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Auth state
  String? _apiKey;
  String? _apiSecret;
  String? _sessionCookie;
  Map<String, dynamic>? _currentUser;

  // In-memory caches (cleared on login/logout)
  List<String>? _leaveTypesCache;
  List<String>? _expenseTypesCache;

  // Public getters
  String get baseUrl => _baseUrl;
  Map<String, dynamic>? get currentUser => _currentUser;

  // ═══════════════════════════════════════════════════════════════════════════
  // AUTH METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Initialize from secure storage (call on app start).
  Future<void> init() async {
    _apiKey = await _storage.read(key: 'api_key');
    _apiSecret = await _storage.read(key: 'api_secret');
    _sessionCookie = await _storage.read(key: 'session_cookie');
  }

  /// Check whether we have stored credentials.
  Future<bool> isLoggedIn() async {
    await init();
    return (_sessionCookie != null || (_apiKey != null && _apiSecret != null));
  }

  /// Login with username/password via `POST /api/method/login`.
  /// Returns `{success: true, user: {...}}` or `{success: false, message: ...}`.
  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/api/method/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'usr': username, 'pwd': password}),
    );
    if (response.statusCode == 200) {
      final cookies = response.headers['set-cookie'];
      if (cookies != null) {
        _sessionCookie = cookies;
        await _storage.write(key: 'session_cookie', value: cookies);
      }
      await _storage.write(key: 'username', value: username);
      _clearCaches();
      _currentUser = await getLoggedUser();
      return {'success': true, 'user': _currentUser};
    } else {
      final body = jsonDecode(response.body);
      return {'success': false, 'message': body['message'] ?? 'Login failed'};
    }
  }

  /// Login with API key/secret via `Authorization: token api_key:api_secret`.
  Future<Map<String, dynamic>> loginWithApiKeys(
      String apiKey, String apiSecret) async {
    _apiKey = apiKey;
    _apiSecret = apiSecret;
    await _storage.write(key: 'api_key', value: apiKey);
    await _storage.write(key: 'api_secret', value: apiSecret);
    _clearCaches();
    try {
      _currentUser = await getLoggedUser();
      return {'success': true, 'user': _currentUser};
    } catch (e) {
      return {'success': false, 'message': 'Invalid API credentials'};
    }
  }

  /// Logout: call server, then wipe local state.
  Future<void> logout() async {
    try {
      await http.post(
        Uri.parse('$_baseUrl/api/method/logout'),
        headers: _getHeaders(),
      );
    } catch (_) {}
    await _storage.deleteAll();
    _apiKey = null;
    _apiSecret = null;
    _sessionCookie = null;
    _currentUser = null;
    _clearCaches();
  }

  void _clearCaches() {
    _leaveTypesCache = null;
    _expenseTypesCache = null;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CORE HTTP
  // ═══════════════════════════════════════════════════════════════════════════

  Map<String, String> _getHeaders() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_apiKey != null && _apiSecret != null) {
      headers['Authorization'] = 'token $_apiKey:$_apiSecret';
    }
    if (_sessionCookie != null) {
      headers['Cookie'] = _sessionCookie!;
    }
    return headers;
  }

  /// HTTP GET with optional query parameters.
  Future<dynamic> get(String endpoint, {Map<String, String>? params}) async {
    final uri =
        Uri.parse('$_baseUrl$endpoint').replace(queryParameters: params);
    final response = await http.get(uri, headers: _getHeaders());
    return _handleResponse(response);
  }

  /// HTTP POST with optional JSON body.
  Future<dynamic> post(String endpoint, {Map<String, dynamic>? body}) async {
    final response = await http.post(
      Uri.parse('$_baseUrl$endpoint'),
      headers: _getHeaders(),
      body: body != null ? jsonEncode(body) : null,
    );
    return _handleResponse(response);
  }

  /// HTTP PUT with optional JSON body.
  Future<dynamic> put(String endpoint, {Map<String, dynamic>? body}) async {
    final response = await http.put(
      Uri.parse('$_baseUrl$endpoint'),
      headers: _getHeaders(),
      body: body != null ? jsonEncode(body) : null,
    );
    return _handleResponse(response);
  }

  /// HTTP DELETE.
  Future<dynamic> delete(String endpoint) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl$endpoint'),
      headers: _getHeaders(),
    );
    return _handleResponse(response);
  }

  /// Parse response. 2xx -> decoded JSON. 401/403 -> session error.
  /// Other errors -> extract human-readable message from exception field
  /// and/or _server_messages.
  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty
          ? jsonDecode(response.body)
          : {'message': 'Success'};
    } else if (response.statusCode == 401 || response.statusCode == 403) {
      throw ApiException(
        'Session expired. Please login again.',
        statusCode: response.statusCode,
      );
    } else {
      String msg = 'Request failed';
      if (response.body.isNotEmpty) {
        try {
          final body = jsonDecode(response.body);
          // ERPNext validation errors come in 'exception' field
          final raw = body['exception']?.toString() ??
              body['message']?.toString() ??
              body['exc']?.toString() ??
              '';
          // Strip exception class prefix e.g. "frappe.exceptions.ValidationError: ..."
          final colonIdx = raw.indexOf(': ');
          if (colonIdx >= 0 && colonIdx < 80) {
            msg = raw.substring(colonIdx + 2).trim();
          } else if (raw.isNotEmpty) {
            msg = raw.split('\n').first.trim();
          }
          // Check _server_messages for friendlier text
          if (body['_server_messages'] != null) {
            try {
              final smsgs = jsonDecode(body['_server_messages'] as String);
              if (smsgs is List && smsgs.isNotEmpty) {
                final first = jsonDecode(smsgs[0] as String);
                if (first['message'] != null) {
                  msg = first['message'].toString();
                }
              }
            } catch (_) {}
          }
        } catch (_) {}
      }
      throw ApiException(msg, statusCode: response.statusCode);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // GENERIC RESOURCE HELPERS
  // ═══════════════════════════════════════════════════════════════════════════

  /// `GET /api/method/frappe.client.get_list` — returns `{message: [...]}`.
  /// Uses GET with query parameters (the working approach for this server).
  Future<List<dynamic>> getList(
    String doctype, {
    List<String>? fields,
    List<dynamic>? filters,
    String? orderBy,
    int? limitStart,
    int? limitPageLength,
  }) async {
    final params = <String, String>{'doctype': doctype};
    if (fields != null) params['fields'] = jsonEncode(fields);
    if (filters != null) params['filters'] = jsonEncode(filters);
    if (orderBy != null) params['order_by'] = orderBy;
    if (limitStart != null) params['limit_start'] = limitStart.toString();
    if (limitPageLength != null) {
      params['limit_page_length'] = limitPageLength.toString();
    }
    final res =
        await get('/api/method/frappe.client.get_list', params: params);
    return res['message'] ?? res['data'] ?? [];
  }

  /// `GET /api/resource/{doctype}/{name}` — returns `{data: {...}}`.
  /// Name is URL-encoded (Arabic employee IDs, etc.).
  Future<Map<String, dynamic>> getDoc(String doctype, String name) async {
    final encodedName = Uri.encodeComponent(name);
    final res = await get('/api/resource/$doctype/$encodedName');
    return res['data'] ?? res;
  }

  /// `POST /api/resource/{doctype}` — create a new document.
  Future<Map<String, dynamic>> createDoc(
      String doctype, Map<String, dynamic> data) async {
    final res = await post('/api/resource/$doctype', body: data);
    return res['data'] ?? res;
  }

  /// `PUT /api/resource/{doctype}/{name}` — update an existing document.
  Future<Map<String, dynamic>> updateDoc(
      String doctype, String name, Map<String, dynamic> data) async {
    final encodedName = Uri.encodeComponent(name);
    final res = await put('/api/resource/$doctype/$encodedName', body: data);
    return res['data'] ?? res;
  }

  /// `DELETE /api/resource/{doctype}/{name}` — delete a document.
  Future<dynamic> deleteDoc(String doctype, String name) async {
    final encodedName = Uri.encodeComponent(name);
    return await delete('/api/resource/$doctype/$encodedName');
  }

  /// Call any server method via `POST /api/method/{method}`.
  Future<Map<String, dynamic>> callMethod(
      String method, Map<String, dynamic> args) async {
    return await post('/api/method/$method', body: args);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // EMPLOYEE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get the current logged-in user's employee record.
  /// Fetches from Employee getList; falls back to auth endpoint.
  Future<Map<String, dynamic>> getLoggedUser() async {
    final res = await get('/api/method/frappe.client.get_list', params: {
      'doctype': 'Employee',
      'filters': '[]',
      'fields':
          '["name","employee_name","designation","department","company","image","date_of_joining","status"]',
      'limit_page_length': '1',
    });
    final list = res['message'] ?? res['data'] ?? [];
    if ((list as List).isNotEmpty) return list[0];
    // Fallback: at least get the email
    final userRes = await get('/api/method/frappe.auth.get_logged_user');
    return {'email': userRes['message']};
  }

  /// `POST /api/method/hrms.api.get_current_user_info`
  /// Returns `{name, full_name, roles[]}`.
  Future<Map<String, dynamic>> getCurrentUserInfo() async {
    final res = await post('/api/method/hrms.api.get_current_user_info');
    return res['message'] ?? {};
  }

  /// `POST /api/method/hrms.api.get_current_employee_info`
  /// Returns `{name, designation, department, company, reports_to, user_id}`.
  /// Returns `{}` if no employee is linked to the current user.
  Future<Map<String, dynamic>> getCurrentEmployeeInfo() async {
    final res = await post('/api/method/hrms.api.get_current_employee_info');
    return res['message'] ?? {};
  }

  /// `POST /api/method/hrms.api.get_all_employees`
  /// Returns a list of all employees.
  Future<List<dynamic>> getAllEmployees() async {
    final res = await post('/api/method/hrms.api.get_all_employees');
    return res['message'] ?? [];
  }

  /// `GET /api/resource/Employee/{id}` — full employee document.
  /// Employee IDs (Arabic names) are URL-encoded automatically via getDoc.
  Future<Map<String, dynamic>> getEmployee(String employeeId) async {
    return await getDoc('Employee', employeeId);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ATTENDANCE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Create an Employee Checkin.
  /// `POST /api/resource/Employee Checkin`
  /// body: `{employee, log_type: "IN"/"OUT", time, latitude, longitude}`
  Future<Map<String, dynamic>> createCheckin({
    required String employee,
    required String logType,
    String? time,
    double? latitude,
    double? longitude,
  }) async {
    final data = <String, dynamic>{
      'employee': employee,
      'log_type': logType,
      'time': time ?? DateTime.now().toIso8601String(),
    };
    if (latitude != null) data['latitude'] = latitude;
    if (longitude != null) data['longitude'] = longitude;
    return await createDoc('Employee Checkin', data);
  }

  /// Get checkin logs for an employee.
  /// Fields: name, employee, employee_name, log_type, time, shift,
  ///         shift_start, shift_end, latitude, longitude
  Future<List<dynamic>> getCheckinLogs(
    String employee, {
    String? fromDate,
    String? toDate,
    int limitPageLength = 50,
  }) async {
    final filters = <List<dynamic>>[
      ['employee', '=', employee],
    ];
    if (fromDate != null) filters.add(['time', '>=', fromDate]);
    if (toDate != null) filters.add(['time', '<=', toDate]);
    return await getList(
      'Employee Checkin',
      fields: [
        'name', 'employee', 'employee_name', 'log_type', 'time',
        'shift', 'shift_start', 'shift_end', 'latitude', 'longitude',
      ],
      filters: filters,
      orderBy: 'time desc',
      limitPageLength: limitPageLength,
    );
  }

  /// Get attendance records for an employee.
  /// NOTE: Do NOT include `leave_type` — it causes 417 for hr_agent role.
  /// Fields: name, status, attendance_date, working_hours, late_entry,
  ///         early_exit, shift
  Future<List<dynamic>> getAttendance(
    String employee, {
    String? fromDate,
    String? toDate,
    int limitPageLength = 50,
  }) async {
    final filters = <List<dynamic>>[
      ['employee', '=', employee],
    ];
    if (fromDate != null) {
      filters.add(['attendance_date', '>=', fromDate]);
    }
    if (toDate != null) {
      filters.add(['attendance_date', '<=', toDate]);
    }
    return await getList(
      'Attendance',
      fields: [
        'name', 'status', 'attendance_date', 'working_hours',
        'late_entry', 'early_exit', 'shift',
      ],
      filters: filters,
      orderBy: 'attendance_date desc',
      limitPageLength: limitPageLength,
    );
  }

  /// `POST /api/method/hrms.api.get_attendance_calendar_events`
  /// args: `{employee, from_date, to_date}`
  /// Returns `{"2026-03-06": "Holiday", ...}`.
  Future<Map<String, dynamic>> getAttendanceCalendarEvents({
    required String employee,
    required String fromDate,
    required String toDate,
  }) async {
    final res = await post(
      '/api/method/hrms.api.get_attendance_calendar_events',
      body: {'employee': employee, 'from_date': fromDate, 'to_date': toDate},
    );
    return res['message'] ?? {};
  }

  /// `POST /api/method/hrms.api.get_hr_settings`
  /// Returns `{allow_employee_checkin_from_mobile_app, allow_geolocation_tracking, ...}`.
  Future<Map<String, dynamic>> getHrSettings() async {
    final res = await post('/api/method/hrms.api.get_hr_settings');
    return res['message'] ?? {};
  }

  /// Attendance summary for a given month.
  Future<Map<String, int>> getAttendanceSummary(String employee) async {
    final now = DateTime.now();
    final monthStart =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
    final list = await getList(
      'Attendance',
      fields: ['status'],
      filters: [
        ['employee', '=', employee],
        ['attendance_date', '>=', monthStart],
      ],
      limitPageLength: 50,
    );
    final summary = <String, int>{
      'Present': 0,
      'Absent': 0,
      'On Leave': 0,
      'Half Day': 0,
    };
    for (final a in list) {
      final s = a['status']?.toString() ?? '';
      summary[s] = (summary[s] ?? 0) + 1;
    }
    return summary;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // LEAVE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// `POST /api/method/hrms.api.get_leave_types`
  /// args: `{employee, date}` — returns list of leave type names (may be Arabic).
  Future<List<String>> getLeaveTypesHrms(String employee, {String? date}) async {
    final args = <String, dynamic>{'employee': employee};
    if (date != null) args['date'] = date;
    final res =
        await post('/api/method/hrms.api.get_leave_types', body: args);
    final list = res['message'];
    if (list is List) return list.map((e) => e.toString()).toList();
    return [];
  }

  /// Fetch leave types from Leave Type doctype (cached per session).
  /// Fallback approach that does not require employee context.
  Future<List<String>> getLeaveTypes() async {
    if (_leaveTypesCache != null) return _leaveTypesCache!;
    final list = await getList(
      'Leave Type',
      fields: ['name'],
      limitPageLength: 50,
    );
    _leaveTypesCache = list.map((e) => e['name'].toString()).toList();
    return _leaveTypesCache!;
  }

  /// `POST /api/method/hrms.api.get_leave_balance_map`
  /// args: `{employee}`
  /// Returns `{"leave_type": {allocated_leaves, balance_leaves}, ...}`.
  Future<Map<String, dynamic>> getLeaveBalanceMap(String employee) async {
    final res = await post(
      '/api/method/hrms.api.get_leave_balance_map',
      body: {'employee': employee},
    );
    return res['message'] ?? {};
  }

  /// `POST /api/method/hrms.hr.doctype.leave_application.leave_application.get_leave_balance_on`
  /// args: `{employee, date, leave_type}` — returns balance as double.
  Future<double> getLeaveBalanceOn({
    required String employee,
    required String date,
    required String leaveType,
  }) async {
    final res = await post(
      '/api/method/hrms.hr.doctype.leave_application.leave_application.get_leave_balance_on',
      body: {'employee': employee, 'date': date, 'leave_type': leaveType},
    );
    return double.tryParse(res['message']?.toString() ?? '0') ?? 0.0;
  }

  /// Get leave applications for an employee.
  /// Fields: name, leave_type, from_date, to_date, total_leave_days, status,
  ///         description, posting_date, leave_approver, half_day, half_day_date
  Future<List<dynamic>> getLeaveApplications(
    String employee, {
    int limitPageLength = 30,
  }) async {
    return await getList(
      'Leave Application',
      fields: [
        'name', 'leave_type', 'from_date', 'to_date', 'total_leave_days',
        'status', 'description', 'posting_date', 'leave_approver',
        'half_day', 'half_day_date',
      ],
      filters: [
        ['employee', '=', employee],
      ],
      orderBy: 'posting_date desc',
      limitPageLength: limitPageLength,
    );
  }

  /// `POST /api/resource/Leave Application` — create a new leave application.
  Future<Map<String, dynamic>> createLeaveApplication({
    required String employee,
    required String leaveType,
    required String fromDate,
    required String toDate,
    bool halfDay = false,
    String? halfDayDate,
    String? description,
    String? leaveApprover,
    String? postingDate,
  }) async {
    final data = <String, dynamic>{
      'employee': employee,
      'leave_type': leaveType,
      'from_date': fromDate,
      'to_date': toDate,
      'half_day': halfDay ? 1 : 0,
      'status': 'Open',
      'posting_date':
          postingDate ?? DateTime.now().toIso8601String().split('T')[0],
    };
    if (halfDayDate != null) data['half_day_date'] = halfDayDate;
    if (description != null) data['description'] = description;
    if (leaveApprover != null) data['leave_approver'] = leaveApprover;
    return await createDoc('Leave Application', data);
  }

  /// `POST /api/method/hrms.api.get_leave_approval_details`
  /// args: `{employee}`
  /// Returns `{leave_approver, leave_approver_name, department_approvers[], is_mandatory}`.
  Future<Map<String, dynamic>> getLeaveApprovalDetails(
      String employee) async {
    final res = await post(
      '/api/method/hrms.api.get_leave_approval_details',
      body: {'employee': employee},
    );
    return res['message'] ?? {};
  }

  /// `POST /api/method/hrms.hr.doctype.leave_application.leave_application.get_number_of_leave_days`
  /// args: `{employee, leave_type, from_date, to_date, half_day, half_day_date}`
  Future<double> getNumberOfLeaveDays({
    required String employee,
    required String leaveType,
    required String fromDate,
    required String toDate,
    bool halfDay = false,
    String? halfDayDate,
  }) async {
    final args = <String, dynamic>{
      'employee': employee,
      'leave_type': leaveType,
      'from_date': fromDate,
      'to_date': toDate,
      'half_day': halfDay ? 1 : 0,
    };
    if (halfDayDate != null) args['half_day_date'] = halfDayDate;
    final res = await post(
      '/api/method/hrms.hr.doctype.leave_application.leave_application.get_number_of_leave_days',
      body: args,
    );
    return double.tryParse(res['message']?.toString() ?? '0') ?? 0.0;
  }

  /// Get leave allocations for an employee.
  Future<List<dynamic>> getLeaveAllocations(
    String employee, {
    int limitPageLength = 20,
  }) async {
    return await getList(
      'Leave Allocation',
      fields: [
        'name', 'leave_type', 'total_leaves_allocated',
        'new_leaves_allocated', 'unused_leaves',
      ],
      filters: [
        ['employee', '=', employee],
        ['docstatus', '=', 1],
      ],
      limitPageLength: limitPageLength,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // EXPENSE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// `POST /api/method/hrms.api.get_expense_claim_types`
  /// Returns `[{name, description}, ...]`.
  Future<List<dynamic>> getExpenseClaimTypesHrms() async {
    final res =
        await post('/api/method/hrms.api.get_expense_claim_types');
    return res['message'] ?? [];
  }

  /// Fetch expense claim type names from doctype (cached per session).
  Future<List<String>> getExpenseClaimTypes() async {
    if (_expenseTypesCache != null) return _expenseTypesCache!;
    final list = await getList(
      'Expense Claim Type',
      fields: ['name'],
      limitPageLength: 50,
    );
    _expenseTypesCache = list.map((e) => e['name'].toString()).toList();
    return _expenseTypesCache!;
  }

  /// Get expense claims for an employee.
  /// Fields: name, posting_date, total_claimed_amount, total_sanctioned_amount,
  ///         status, approval_status, expense_approver
  Future<List<dynamic>> getExpenseClaims(
    String employee, {
    int limit = 20,
  }) async {
    return await getList(
      'Expense Claim',
      fields: [
        'name', 'posting_date', 'total_claimed_amount',
        'total_sanctioned_amount', 'status', 'approval_status',
        'expense_approver',
      ],
      filters: [
        ['employee', '=', employee],
      ],
      orderBy: 'posting_date desc',
      limitPageLength: limit,
    );
  }

  /// `GET /api/resource/Expense Claim/{name}` — full doc with `expenses` child table.
  Future<Map<String, dynamic>> getExpenseClaim(String name) async {
    return await getDoc('Expense Claim', name);
  }

  /// `POST /api/resource/Expense Claim` — create a new expense claim.
  /// `expenses` is a list of `{expense_date, expense_type, amount,
  ///   sanctioned_amount, description}`.
  Future<Map<String, dynamic>> createExpenseClaim({
    required String employee,
    required String postingDate,
    String? company,
    String? expenseApprover,
    required List<Map<String, dynamic>> expenses,
  }) async {
    final data = <String, dynamic>{
      'employee': employee,
      'posting_date': postingDate,
      'expenses': expenses,
    };
    if (company != null) data['company'] = company;
    if (expenseApprover != null) data['expense_approver'] = expenseApprover;
    return await createDoc('Expense Claim', data);
  }

  /// `POST /api/method/hrms.api.get_expense_approval_details`
  /// args: `{employee}` — same structure as leave approval.
  Future<Map<String, dynamic>> getExpenseApprovalDetails(
      String employee) async {
    final res = await post(
      '/api/method/hrms.api.get_expense_approval_details',
      body: {'employee': employee},
    );
    return res['message'] ?? {};
  }

  /// `POST /api/method/hrms.api.get_expense_claim_summary`
  /// args: `{employee}`
  Future<Map<String, dynamic>> getExpenseClaimSummary(
      String employee) async {
    final res = await post(
      '/api/method/hrms.api.get_expense_claim_summary',
      body: {'employee': employee},
    );
    return res['message'] ?? {};
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SALARY METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get salary slips for an employee.
  /// Fields: name, posting_date, net_pay, gross_pay, total_deduction, status,
  ///         start_date, end_date
  Future<List<dynamic>> getSalarySlips(
    String employee, {
    int limit = 12,
  }) async {
    return await getList(
      'Salary Slip',
      fields: [
        'name', 'posting_date', 'net_pay', 'gross_pay', 'total_deduction',
        'status', 'start_date', 'end_date',
      ],
      filters: [
        ['employee', '=', employee],
      ],
      orderBy: 'posting_date desc',
      limitPageLength: limit,
    );
  }

  /// `GET /api/resource/Salary Slip/{name}` — full doc with earnings[] and
  /// deductions[] child tables.
  Future<Map<String, dynamic>> getSalarySlip(String name) async {
    return await getDoc('Salary Slip', name);
  }

  /// Get salary structure assignments for an employee.
  Future<List<dynamic>> getSalaryStructureAssignments(
    String employee, {
    int limitPageLength = 10,
  }) async {
    return await getList(
      'Salary Structure Assignment',
      fields: ['name', 'salary_structure', 'from_date', 'base', 'company'],
      filters: [
        ['employee', '=', employee],
        ['docstatus', '=', 1],
      ],
      orderBy: 'from_date desc',
      limitPageLength: limitPageLength,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SHIFT METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// `POST /api/method/hrms.api.get_shifts`
  /// args: `{employee}`
  /// Returns `[{name, shift_type, start_date, end_date, start_time, end_time}]`.
  Future<List<dynamic>> getShifts(String employee) async {
    final res = await post(
      '/api/method/hrms.api.get_shifts',
      body: {'employee': employee},
    );
    return res['message'] ?? [];
  }

  /// Get shift types via get_list.
  /// Fields: name, start_time, end_time (NO restricted fields!).
  Future<List<dynamic>> getShiftTypes({int limitPageLength = 20}) async {
    return await getList(
      'Shift Type',
      fields: ['name', 'start_time', 'end_time'],
      limitPageLength: limitPageLength,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // EMPLOYEE ADVANCE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get employee advances.
  Future<List<dynamic>> getEmployeeAdvances(
    String employee, {
    int limitPageLength = 20,
  }) async {
    return await getList(
      'Employee Advance',
      fields: [
        'name', 'posting_date', 'advance_amount', 'paid_amount',
        'claimed_amount', 'return_amount', 'status', 'purpose',
      ],
      filters: [
        ['employee', '=', employee],
      ],
      orderBy: 'posting_date desc',
      limitPageLength: limitPageLength,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TASK METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get tasks assigned to a user (filter by _assign like %userEmail%).
  Future<List<dynamic>> getMyTasks(
    String userEmail, {
    int limit = 20,
  }) async {
    return await getList(
      'Task',
      fields: [
        'name', 'subject', 'status', 'priority', 'exp_end_date',
        'project', 'description',
      ],
      filters: [
        ['_assign', 'like', '%$userEmail%'],
      ],
      orderBy: 'modified desc',
      limitPageLength: limit,
    );
  }

  /// `PUT /api/resource/Task/{name}` — update task status.
  Future<Map<String, dynamic>> updateTaskStatus(
      String taskName, String status) async {
    return await updateDoc('Task', taskName, {'status': status});
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // NOTIFICATION METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get notification logs.
  Future<List<dynamic>> getNotifications({int limit = 20}) async {
    return await getList(
      'Notification Log',
      fields: ['name', 'subject', 'email_content', 'creation', 'read'],
      orderBy: 'creation desc',
      limitPageLength: limit,
    );
  }

  /// `POST /api/method/hrms.api.get_unread_notifications_count`
  /// Returns the count as int.
  Future<int> getUnreadNotificationsCount() async {
    final res =
        await post('/api/method/hrms.api.get_unread_notifications_count');
    return int.tryParse(res['message']?.toString() ?? '0') ?? 0;
  }

  /// `POST /api/method/hrms.api.mark_all_notifications_as_read`
  Future<void> markAllNotificationsAsRead() async {
    await post('/api/method/hrms.api.mark_all_notifications_as_read');
  }

  /// Mark a single notification as read.
  /// Uses `frappe.client.set_value`.
  Future<void> markNotificationAsRead(String notificationName) async {
    await setValue(
      doctype: 'Notification Log',
      name: notificationName,
      fieldname: 'read',
      value: 1,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // HOLIDAY METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// `POST /api/method/hrms.api.get_holidays_for_employee`
  /// args: `{employee}`
  Future<List<dynamic>> getHolidaysForEmployee(String employee) async {
    final res = await post(
      '/api/method/hrms.api.get_holidays_for_employee',
      body: {'employee': employee},
    );
    final msg = res['message'];
    if (msg is List) return msg;
    return [];
  }

  /// Get company info via get_list.
  Future<List<dynamic>> getCompanies({int limitPageLength = 10}) async {
    return await getList(
      'Company',
      fields: ['name', 'default_currency', 'country'],
      limitPageLength: limitPageLength,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // UTILITY METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// `POST /api/method/frappe.client.get_count`
  /// body: `{doctype, filters}`
  Future<int> getCount(String doctype,
      {Map<String, dynamic>? filters}) async {
    final body = <String, dynamic>{'doctype': doctype};
    if (filters != null) body['filters'] = filters;
    final res =
        await post('/api/method/frappe.client.get_count', body: body);
    return int.tryParse(res['message']?.toString() ?? '0') ?? 0;
  }

  /// `POST /api/method/frappe.client.get_value`
  /// body: `{doctype, fieldname, filters}`
  Future<dynamic> getValue({
    required String doctype,
    required String fieldname,
    Map<String, dynamic>? filters,
  }) async {
    final body = <String, dynamic>{
      'doctype': doctype,
      'fieldname': fieldname,
    };
    if (filters != null) body['filters'] = filters;
    final res =
        await post('/api/method/frappe.client.get_value', body: body);
    return res['message'];
  }

  /// `POST /api/method/frappe.client.set_value`
  /// body: `{doctype, name, fieldname, value}`
  Future<dynamic> setValue({
    required String doctype,
    required String name,
    required String fieldname,
    required dynamic value,
  }) async {
    final res = await post('/api/method/frappe.client.set_value', body: {
      'doctype': doctype,
      'name': name,
      'fieldname': fieldname,
      'value': value,
    });
    return res['message'];
  }

  /// `POST /api/method/frappe.client.submit`
  /// body: `{doctype, name}` — submit a draft document.
  Future<dynamic> submitDoc(String doctype, String name) async {
    final res = await post('/api/method/frappe.client.submit', body: {
      'doctype': doctype,
      'name': name,
    });
    return res['message'];
  }

  /// `POST /api/method/frappe.client.cancel`
  /// body: `{doctype, name}` — cancel a submitted document.
  Future<dynamic> cancelDoc(String doctype, String name) async {
    final res = await post('/api/method/frappe.client.cancel', body: {
      'doctype': doctype,
      'name': name,
    });
    return res['message'];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // FILE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Upload a file via `POST /api/method/upload_file` (multipart form data).
  Future<Map<String, dynamic>> uploadFile({
    required String filePath,
    required String fileName,
    String? doctype,
    String? docname,
    String? fieldname,
    bool isPrivate = true,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/method/upload_file');
    final request = http.MultipartRequest('POST', uri);

    // Auth headers (MultipartRequest headers are separate)
    if (_apiKey != null && _apiSecret != null) {
      request.headers['Authorization'] = 'token $_apiKey:$_apiSecret';
    }
    if (_sessionCookie != null) {
      request.headers['Cookie'] = _sessionCookie!;
    }

    request.files.add(await http.MultipartFile.fromPath('file', filePath,
        filename: fileName));
    if (doctype != null) request.fields['doctype'] = doctype;
    if (docname != null) request.fields['docname'] = docname;
    if (fieldname != null) request.fields['fieldname'] = fieldname;
    request.fields['is_private'] = isPrivate ? '1' : '0';

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final result = _handleResponse(response);
    return result['message'] ?? result;
  }

  /// Build a full URL for a file path stored on the server.
  String getFileUrl(String fileUrl) {
    if (fileUrl.startsWith('http')) return fileUrl;
    return '$_baseUrl$fileUrl';
  }
}

// =============================================================================
// API Exception
// =============================================================================

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}
