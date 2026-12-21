import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// =============================================================================
// ERPNext API Service — Singleton
// Connects to ERPNext 16 + HRMS via match_hr.api.mobile wrapper
// Auth: session cookie (username/password) OR token (api_key:api_secret)
// All match_hr.api.mobile.* endpoints return:
//   {success: true/false, data: ..., message_en: ..., message_ar: ...}
// =============================================================================

class ErpNextApiService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  static final ErpNextApiService _instance = ErpNextApiService._internal();
  factory ErpNextApiService() => _instance;
  ErpNextApiService._internal();

  static const String _defaultBaseUrl = 'https://test2.matchprosys.com';
  String _baseUrl = _defaultBaseUrl;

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

  /// Set the ERP site URL dynamically (from license bound_site_url)
  void setBaseUrl(String url) {
    // Remove trailing slash if present
    _baseUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }
  Map<String, dynamic>? get currentUser => _currentUser;

  // ═══════════════════════════════════════════════════════════════════════════
  // AUTH METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> init() async {
    _apiKey = await _storage.read(key: 'api_key');
    _apiSecret = await _storage.read(key: 'api_secret');
    _sessionCookie = await _storage.read(key: 'session_cookie');
  }

  Future<bool> isLoggedIn() async {
    await init();
    return (_sessionCookie != null || (_apiKey != null && _apiSecret != null));
  }

  /// Login via match_hr mobile wrapper.
  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/api/method/match_hr.api.mobile.auth.login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'usr': username, 'pwd': password}),
    );
    // Save session cookie regardless of envelope
    final cookies = response.headers['set-cookie'];
    if (cookies != null) {
      _sessionCookie = cookies;
      await _storage.write(key: 'session_cookie', value: cookies);
    }
    final body = _parseJson(response);
    final envelope = body['message'] ?? body;
    if (envelope['success'] == true) {
      await _storage.write(key: 'username', value: username);
      _clearCaches();
      _currentUser = envelope['data'];
      return {'success': true, 'user': _currentUser};
    } else {
      return {
        'success': false,
        'message_en': envelope['message_en'] ?? 'Login failed',
        'message_ar': envelope['message_ar'] ?? 'فشل تسجيل الدخول',
      };
    }
  }

  /// Login with API key/secret.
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
      return {
        'success': false,
        'message_en': 'Invalid API credentials',
        'message_ar': 'بيانات API غير صالحة',
      };
    }
  }

  Future<void> logout() async {
    try {
      await _callMobile('auth.logout');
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

  void _logRequest(String method, Uri uri, {dynamic body}) {
    debugPrint('┌── API $method ──────────────────────────────');
    debugPrint('│ URL: $uri');
    if (body != null) debugPrint('│ BODY: $body');
  }

  void _logResponse(String method, Uri uri, http.Response response) {
    final status = response.statusCode;
    final tag = status >= 200 && status < 300 ? '✓' : '✗';
    debugPrint('│ $tag STATUS: $status');
    final preview = response.body.length > 500
        ? '${response.body.substring(0, 500)}...'
        : response.body;
    debugPrint('│ RESPONSE: $preview');
    debugPrint('└─────────────────────────────────────────────');
  }

  Future<dynamic> get(String endpoint, {Map<String, String>? params}) async {
    final uri =
        Uri.parse('$_baseUrl$endpoint').replace(queryParameters: params);
    _logRequest('GET', uri);
    final response = await http.get(uri, headers: _getHeaders());
    _logResponse('GET', uri, response);
    return _handleResponse(response);
  }

  Future<dynamic> post(String endpoint, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$_baseUrl$endpoint');
    _logRequest('POST', uri, body: body);
    final response = await http.post(
      uri,
      headers: _getHeaders(),
      body: body != null ? jsonEncode(body) : null,
    );
    _logResponse('POST', uri, response);
    return _handleResponse(response);
  }

  Future<dynamic> put(String endpoint, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$_baseUrl$endpoint');
    _logRequest('PUT', uri, body: body);
    final response = await http.put(
      uri,
      headers: _getHeaders(),
      body: body != null ? jsonEncode(body) : null,
    );
    _logResponse('PUT', uri, response);
    return _handleResponse(response);
  }

  Future<dynamic> delete(String endpoint) async {
    final uri = Uri.parse('$_baseUrl$endpoint');
    _logRequest('DELETE', uri);
    final response = await http.delete(
      uri,
      headers: _getHeaders(),
    );
    _logResponse('DELETE', uri, response);
    return _handleResponse(response);
  }

  /// Calls a match_hr.api.mobile.* method and unwraps the standard envelope.
  /// Returns the `data` field on success, throws [ApiException] on failure.
  Future<dynamic> _callMobile(String method, {Map<String, dynamic>? body}) async {
    final res = await post(
      '/api/method/match_hr.api.mobile.$method',
      body: body,
    );
    final envelope = res['message'] ?? res;
    if (envelope is Map && envelope['success'] == true) {
      return envelope['data'];
    } else if (envelope is Map && envelope['success'] == false) {
      throw ApiException(
        envelope['message_en']?.toString() ?? 'Request failed',
        messageAr: envelope['message_ar']?.toString(),
      );
    }
    // Non-envelope response (shouldn't happen, but be safe)
    return envelope;
  }

  /// Parse raw Frappe/ERPNext response (for non-mobile endpoints).
  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty
          ? jsonDecode(response.body)
          : {'message': 'Success'};
    } else if (response.statusCode == 401 || response.statusCode == 403) {
      throw ApiException(
        'Session expired. Please login again.',
        messageAr: 'انتهت الجلسة. يرجى تسجيل الدخول مجدداً.',
        statusCode: response.statusCode,
      );
    } else {
      String msgEn = _httpStatusMessage(response.statusCode);
      String? msgAr;
      if (response.body.isNotEmpty) {
        try {
          final body = jsonDecode(response.body);
          // Check if it's a match_hr envelope
          final envelope = body['message'];
          if (envelope is Map && envelope.containsKey('success')) {
            msgEn = envelope['message_en']?.toString() ?? msgEn;
            msgAr = envelope['message_ar']?.toString();
          } else {
            // Fallback: parse legacy Frappe error format
            if (body['_server_messages'] != null) {
              try {
                final raw = body['_server_messages'];
                final list = raw is String ? jsonDecode(raw) : raw;
                if (list is List && list.isNotEmpty) {
                  final first = list[0] is String ? jsonDecode(list[0]) : list[0];
                  final text = first['message']?.toString() ?? '';
                  if (text.isNotEmpty) {
                    if (_isArabicText(text)) {
                      msgAr = text;
                    } else {
                      msgEn = text;
                    }
                  }
                }
              } catch (_) {}
            }
            if (body['exception'] != null) {
              final clean = _stripClassPrefix(body['exception'].toString());
              if (_isArabicText(clean)) {
                msgAr ??= clean;
              } else if (clean.isNotEmpty) {
                msgEn = clean;
              }
            }
            if (body['exc_type'] != null && msgEn == _httpStatusMessage(response.statusCode)) {
              msgEn = body['exc_type'].toString().replaceAllMapped(
                  RegExp(r'([A-Z])'), (m) => ' ${m[0]}').trim();
            }
          }
        } catch (_) {}
      }
      throw ApiException(msgEn, messageAr: msgAr, statusCode: response.statusCode);
    }
  }

  dynamic _parseJson(http.Response response) {
    return response.body.isNotEmpty ? jsonDecode(response.body) : {};
  }

  static String _stripClassPrefix(String raw) {
    for (final line in raw.split('\n').reversed) {
      final t = line.trim();
      if (t.isEmpty || t.startsWith('File ') || t.startsWith('Traceback')) continue;
      final idx = t.indexOf(': ');
      if (idx > 0 && idx < 80 && t.substring(0, idx).contains('.')) {
        return t.substring(idx + 2).trim();
      }
      return t;
    }
    return raw.split('\n').first.trim();
  }

  static bool _isArabicText(String text) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(text);

  static String _httpStatusMessage(int code) {
    switch (code) {
      case 400: return 'Bad request';
      case 403: return 'Access denied';
      case 404: return 'Record not found';
      case 409: return 'Conflict — record already exists';
      case 417: return 'Validation error';
      case 429: return 'Too many requests — please wait';
      case 500: return 'Server error';
      default:  return 'Request failed (HTTP $code)';
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // GENERIC RESOURCE HELPERS (raw Frappe — used by screens that need get_list)
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<dynamic>> getList(
    String doctype, {
    List<String>? fields,
    List<dynamic>? filters,
    String? orderBy,
    int? limitStart,
    int? limitPageLength,
  }) async {
    final body = <String, dynamic>{'doctype': doctype};
    if (fields != null) body['fields'] = fields;
    if (filters != null) body['filters'] = filters;
    if (orderBy != null) body['order_by'] = orderBy;
    if (limitStart != null) body['limit_start'] = limitStart;
    if (limitPageLength != null) body['limit_page_length'] = limitPageLength;
    final data = await _callMobile('doc.get_list', body: body);
    if (data is List) return data;
    return [];
  }

  Future<Map<String, dynamic>> getDoc(String doctype, String name) async {
    final data = await _callMobile('doc.get_doc', body: {
      'doctype': doctype,
      'name': name,
    });
    return data is Map<String, dynamic> ? data : {};
  }

  Future<Map<String, dynamic>> createDoc(
      String doctype, Map<String, dynamic> data) async {
    final result = await _callMobile('doc.create_doc', body: {
      'doctype': doctype,
      'data': data,
    });
    return result is Map<String, dynamic> ? result : {};
  }

  Future<Map<String, dynamic>> updateDoc(
      String doctype, String name, Map<String, dynamic> data) async {
    final result = await _callMobile('doc.update_doc', body: {
      'doctype': doctype,
      'name': name,
      'data': data,
    });
    return result is Map<String, dynamic> ? result : {};
  }

  Future<dynamic> deleteDoc(String doctype, String name) async {
    final encodedName = Uri.encodeComponent(name);
    return await delete('/api/resource/$doctype/$encodedName');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // EMPLOYEE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getLoggedUser() async {
    final data = await _callMobile('auth.get_current_employee_info');
    if (data is Map<String, dynamic> && data.isNotEmpty) return data;
    // Fallback
    final user = await _callMobile('auth.get_logged_user');
    return {'email': user};
  }

  Future<Map<String, dynamic>> getCurrentUserInfo() async {
    final data = await _callMobile('auth.get_current_user_info');
    return data is Map<String, dynamic> ? data : {};
  }

  Future<Map<String, dynamic>> getCurrentEmployeeInfo() async {
    final data = await _callMobile('auth.get_current_employee_info');
    return data is Map<String, dynamic> ? data : {};
  }

  Future<List<dynamic>> getAllEmployees() async {
    final data = await _callMobile('employee.get_all_employees');
    return data is List ? data : [];
  }

  Future<Map<String, dynamic>> getEmployee(String employeeId) async {
    final data = await _callMobile('employee.get_employee', body: {
      'employee_id': employeeId,
    });
    return data is Map<String, dynamic> ? data : {};
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ATTENDANCE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> createCheckin({
    required String employee,
    required String logType,
    String? time,
    double? latitude,
    double? longitude,
    String? deviceId,
  }) async {
    final body = <String, dynamic>{
      'employee': employee,
      'log_type': logType,
    };
    if (time != null) body['time'] = time;
    if (latitude != null) body['latitude'] = latitude;
    if (longitude != null) body['longitude'] = longitude;
    if (deviceId != null) body['device_id'] = deviceId;
    final data = await _callMobile('attendance.checkin', body: body);
    return data is Map<String, dynamic> ? data : {};
  }

  Future<List<dynamic>> getCheckinLogs(
    String employee, {
    String? fromDate,
    String? toDate,
    int limitPageLength = 50,
  }) async {
    final body = <String, dynamic>{
      'employee': employee,
      'from_date': fromDate ?? DateTime.now().toIso8601String().split('T')[0],
      'to_date': toDate ?? DateTime.now().toIso8601String().split('T')[0],
      'limit_page_length': limitPageLength,
    };
    final data = await _callMobile('attendance.get_checkins', body: body);
    return data is List ? data : [];
  }

  Future<List<dynamic>> getAttendance(
    String employee, {
    String? fromDate,
    String? toDate,
    int limitPageLength = 50,
  }) async {
    final body = <String, dynamic>{
      'employee': employee,
      'from_date': fromDate ?? '2000-01-01',
      'to_date': toDate ?? DateTime.now().toIso8601String().split('T')[0],
      'limit_page_length': limitPageLength,
    };
    final data = await _callMobile('attendance.get_attendance_list', body: body);
    return data is List ? data : [];
  }

  /// v16: auto-detects employee — no employee param needed.
  Future<Map<String, dynamic>> getAttendanceCalendarEvents({
    required String fromDate,
    required String toDate,
    String? employee, // ignored in v16, kept for compatibility
  }) async {
    final data = await _callMobile('attendance.get_calendar_events', body: {
      'from_date': fromDate,
      'to_date': toDate,
    });
    return data is Map<String, dynamic> ? data : {};
  }

  Future<Map<String, dynamic>> getHrSettings() async {
    final data = await _callMobile('attendance.get_hr_settings');
    return data is Map<String, dynamic> ? data : {};
  }

// ═══════════════════════════════════════════════════════════════════════════
  // LEAVE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<String>> getLeaveTypesHrms(String employee, {String? date}) async {
    final data = await _callMobile('leave.get_leave_types', body: {
      'employee': employee,
      'date': date ?? DateTime.now().toIso8601String().split('T')[0],
    });
    if (data is List) return data.map((e) => e.toString()).toList();
    return [];
  }

  Future<List<String>> getLeaveTypes() async {
    if (_leaveTypesCache != null) return _leaveTypesCache!;
    final list = await getList('Leave Type', fields: ['name'], limitPageLength: 50);
    _leaveTypesCache = list.map((e) => e['name'].toString()).toList();
    return _leaveTypesCache!;
  }

  /// v16: auto-detects employee — no employee param needed.
  Future<Map<String, dynamic>> getLeaveBalanceMap(String employee) async {
    final data = await _callMobile('leave.get_leave_balance_map');
    return data is Map<String, dynamic> ? data : {};
  }

  Future<double> getLeaveBalanceOn({
    required String employee,
    required String date,
    required String leaveType,
  }) async {
    final data = await _callMobile('leave.get_leave_balance_on', body: {
      'employee': employee,
      'leave_type': leaveType,
      'date': date,
    });
    return double.tryParse(data?.toString() ?? '0') ?? 0.0;
  }

  Future<List<dynamic>> getLeaveApplications(
    String employee, {
    int limitPageLength = 30,
  }) async {
    final data = await _callMobile('leave.get_leave_applications', body: {
      'employee': employee,
      'limit': limitPageLength,
    });
    return data is List ? data : [];
  }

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
    final body = <String, dynamic>{
      'employee': employee,
      'leave_type': leaveType,
      'from_date': fromDate,
      'to_date': toDate,
    };
    if (halfDay) body['half_day'] = 1;
    if (halfDayDate != null) body['half_day_date'] = halfDayDate;
    if (description != null) body['description'] = description;
    if (postingDate != null) body['posting_date'] = postingDate;
    if (leaveApprover != null) body['leave_approver'] = leaveApprover;
    final data = await _callMobile('leave.create_leave_application', body: body);
    return data is Map<String, dynamic> ? data : {};
  }

  Future<Map<String, dynamic>> getLeaveApprovalDetails(String employee) async {
    final data = await _callMobile('leave.get_leave_approval_details', body: {
      'employee': employee,
    });
    return data is Map<String, dynamic> ? data : {};
  }

  Future<double> getNumberOfLeaveDays({
    required String employee,
    required String leaveType,
    required String fromDate,
    required String toDate,
    bool halfDay = false,
    String? halfDayDate,
  }) async {
    final body = <String, dynamic>{
      'employee': employee,
      'leave_type': leaveType,
      'from_date': fromDate,
      'to_date': toDate,
      'half_day': halfDay ? 1 : 0,
    };
    if (halfDayDate != null) body['half_day_date'] = halfDayDate;
    final data = await _callMobile('leave.get_number_of_leave_days', body: body);
    return double.tryParse(data?.toString() ?? '0') ?? 0.0;
  }

  Future<List<dynamic>> getLeaveAllocations(
    String employee, {
    int limitPageLength = 20,
  }) async {
    final data = await _callMobile('leave.get_leave_allocations', body: {
      'employee': employee,
      'limit': limitPageLength,
    });
    return data is List ? data : [];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // EXPENSE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<dynamic>> getExpenseClaimTypesHrms() async {
    final data = await _callMobile('expense.get_expense_claim_types');
    return data is List ? data : [];
  }

  Future<List<String>> getExpenseClaimTypes() async {
    if (_expenseTypesCache != null) return _expenseTypesCache!;
    final list = await getExpenseClaimTypesHrms();
    _expenseTypesCache = list.map((e) => (e['name'] ?? e).toString()).toList();
    return _expenseTypesCache!;
  }

  Future<List<dynamic>> getExpenseClaims(String employee, {int limit = 20}) async {
    final data = await _callMobile('expense.get_expense_claims', body: {
      'employee': employee,
      'limit': limit,
    });
    return data is List ? data : [];
  }

  Future<Map<String, dynamic>> getExpenseClaim(String name) async {
    return await getDoc('Expense Claim', name);
  }

  Future<Map<String, dynamic>> createExpenseClaim({
    required String employee,
    required String postingDate,
    String? company,
    String? expenseApprover,
    required List<Map<String, dynamic>> expenses,
  }) async {
    final body = <String, dynamic>{
      'employee': employee,
      'posting_date': postingDate,
      'company': company ?? '',
      'expenses': expenses,
    };
    final data = await _callMobile('expense.create_expense_claim', body: body);
    return data is Map<String, dynamic> ? data : {};
  }

  Future<Map<String, dynamic>> getExpenseApprovalDetails(String employee) async {
    final data = await _callMobile('expense.get_expense_approval_details', body: {
      'employee': employee,
    });
    return data is Map<String, dynamic> ? data : {};
  }

  /// v16: auto-detects employee — no employee param needed.
  Future<Map<String, dynamic>> getExpenseClaimSummary(String employee) async {
    final data = await _callMobile('expense.get_expense_claim_summary');
    return data is Map<String, dynamic> ? data : {};
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SALARY METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  // ─── Approvals (session user as approver) ───────────────────────────────

  /// Leave applications and expense claims waiting for the signed-in user's
  /// decision: {leaves: [...], expenses: [...], count}.
  Future<Map<String, dynamic>> getPendingApprovals() async {
    final data = await _callMobile('approval.get_pending_approvals');
    return data is Map<String, dynamic> ? data : {};
  }

  /// Approves or rejects, then submits. [action] is 'approve' or 'reject'.
  Future<Map<String, dynamic>> decideRequest({
    required String doctype,
    required String name,
    required String action,
    String? reason,
  }) async {
    final data = await _callMobile('approval.decide', body: {
      'doctype': doctype,
      'name': name,
      'action': action,
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    });
    return data is Map<String, dynamic> ? data : {};
  }

  Future<List<dynamic>> getSalarySlips(String employee, {int limit = 12}) async {
    final data = await _callMobile('salary.get_salary_slips', body: {
      'employee': employee,
      'limit': limit,
    });
    return data is List ? data : [];
  }

  Future<Map<String, dynamic>> getSalarySlip(String name) async {
    final data = await _callMobile('salary.get_salary_slip', body: {
      'name': name,
    });
    return data is Map<String, dynamic> ? data : {};
  }

  Future<List<dynamic>> getSalaryStructureAssignments(
    String employee, {
    int limitPageLength = 10,
  }) async {
    final data = await _callMobile('salary.get_salary_structure_assignments', body: {
      'employee': employee,
      'limit': limitPageLength,
    });
    return data is List ? data : [];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SHIFT METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// v16: auto-detects employee — no employee param needed.
  Future<List<dynamic>> getShifts(String employee) async {
    final data = await _callMobile('shift.get_shifts');
    return data is List ? data : [];
  }

  Future<List<dynamic>> getShiftTypes({int limitPageLength = 20}) async {
    final data = await _callMobile('shift.get_shift_types');
    return data is List ? data : [];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // EMPLOYEE ADVANCE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<dynamic>> getEmployeeAdvances(
    String employee, {
    int limitPageLength = 20,
  }) async {
    final data = await _callMobile('advance.get_employee_advances', body: {
      'employee': employee,
      'limit': limitPageLength,
    });
    return data is List ? data : [];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TASK METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<dynamic>> getMyTasks(String userEmail, {int limit = 20}) async {
    final data = await _callMobile('task.get_tasks', body: {'limit': limit});
    return data is List ? data : [];
  }

  Future<Map<String, dynamic>> updateTaskStatus(
      String taskName, String status) async {
    final data = await _callMobile('task.update_task_status', body: {
      'task_name': taskName,
      'status': status,
    });
    return data is Map<String, dynamic> ? data : {};
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // NOTIFICATION METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<dynamic>> getNotifications({int limit = 20}) async {
    final data = await _callMobile('notification.get_notifications', body: {
      'limit': limit,
    });
    return data is List ? data : [];
  }

  Future<int> getUnreadNotificationsCount() async {
    final data = await _callMobile('notification.get_unread_count');
    if (data is Map) return (data['count'] as num?)?.toInt() ?? 0;
    return 0;
  }

  Future<void> markAllNotificationsAsRead() async {
    await _callMobile('notification.mark_all_as_read');
  }

  Future<void> markNotificationAsRead(String notificationName) async {
    await _callMobile('notification.mark_as_read', body: {
      'notification_name': notificationName,
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // OVERTIME & ENHANCED SHIFT ATTENDANCE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Returns attendance summary + overtime info + daily log for a date range.
  Future<Map<String, dynamic>> getAttendanceSummary(
    String employee, {
    required String fromDate,
    required String toDate,
  }) async {
    final data = await _callMobile('overtime.get_attendance_summary', body: {
      'employee': employee,
      'from_date': fromDate,
      'to_date': toDate,
    });
    return data is Map<String, dynamic> ? data : {};
  }

  /// Checkin-based attendance summary for a given month.
  Future<Map<String, dynamic>> getCheckinSummary(
    String employee, {
    required String month,
  }) async {
    final data = await _callMobile('attendance.get_checkin_summary', body: {
      'employee': employee,
      'month': month,
    });
    return data is Map<String, dynamic> ? data : {};
  }

  /// Returns list of overtime slips for an employee.
  Future<List<dynamic>> getOvertimeSlips(
    String employee, {
    String? fromDate,
    String? toDate,
    int limit = 20,
  }) async {
    final body = <String, dynamic>{'employee': employee, 'limit': limit};
    if (fromDate != null) body['from_date'] = fromDate;
    if (toDate != null) body['to_date'] = toDate;
    final data = await _callMobile('overtime.get_overtime_slips', body: body);
    return data is List ? data : [];
  }

  /// Returns monthly overtime trend (12 months) for a year — for charts.
  Future<Map<String, dynamic>> getMonthlyOvertimeTrend(
    String employee, {
    int? year,
  }) async {
    final body = <String, dynamic>{'employee': employee};
    if (year != null) body['year'] = year;
    final data = await _callMobile('overtime.get_monthly_overtime_trend', body: body);
    return data is Map<String, dynamic> ? data : {};
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // HOLIDAY METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<dynamic>> getHolidaysForEmployee(String employee) async {
    final data = await _callMobile('holiday.get_holidays_for_employee', body: {
      'employee': employee,
    });
    return data is List ? data : [];
  }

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

  Future<int> getCount(String doctype, {Map<String, dynamic>? filters}) async {
    final data = await _callMobile('doc.get_count', body: {
      'doctype': doctype,
      if (filters != null) 'filters': filters,
    });
    if (data is Map) return (data['count'] as num?)?.toInt() ?? 0;
    return 0;
  }

  Future<dynamic> getValue({
    required String doctype,
    required String fieldname,
    Map<String, dynamic>? filters,
  }) async {
    return await _callMobile('doc.get_value', body: {
      'doctype': doctype,
      'fieldname': fieldname,
      if (filters != null) 'filters': filters,
    });
  }

  Future<dynamic> setValue({
    required String doctype,
    required String name,
    required String fieldname,
    required dynamic value,
  }) async {
    return await _callMobile('doc.update_doc', body: {
      'doctype': doctype,
      'name': name,
      'data': {fieldname: value},
    });
  }

  Future<dynamic> submitDoc(String doctype, String name) async {
    final res = await post('/api/method/frappe.client.submit', body: {
      'doctype': doctype, 'name': name,
    });
    return res['message'];
  }

  Future<dynamic> cancelDoc(String doctype, String name) async {
    final res = await post('/api/method/frappe.client.cancel', body: {
      'doctype': doctype, 'name': name,
    });
    return res['message'];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // FILE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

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
    if (_apiKey != null && _apiSecret != null) {
      request.headers['Authorization'] = 'token $_apiKey:$_apiSecret';
    }
    if (_sessionCookie != null) {
      request.headers['Cookie'] = _sessionCookie!;
    }
    request.files.add(
        await http.MultipartFile.fromPath('file', filePath, filename: fileName));
    if (doctype != null) request.fields['doctype'] = doctype;
    if (docname != null) request.fields['docname'] = docname;
    if (fieldname != null) request.fields['fieldname'] = fieldname;
    request.fields['is_private'] = isPrivate ? '1' : '0';
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final result = _handleResponse(response);
    return result['message'] ?? result;
  }

  /// Auth headers for loading private files (e.g. the employee photo).
  Map<String, String> get fileHeaders {
    final h = _getHeaders();
    h.remove('Content-Type');
    return h;
  }

  String getFileUrl(String fileUrl) {
    if (fileUrl.startsWith('http')) return fileUrl;
    return '$_baseUrl$fileUrl';
  }

  /// Legacy helper — call any server method directly.
  Future<Map<String, dynamic>> callMethod(
      String method, Map<String, dynamic> args) async {
    return await post('/api/method/$method', body: args);
  }
}

// =============================================================================
// API Exception — bilingual (English + Arabic)
// =============================================================================

class ApiException implements Exception {
  final String message;
  final String? messageAr;
  final int? statusCode;

  ApiException(this.message, {this.messageAr, this.statusCode});

  /// Return Arabic if [isArabic] is true and Arabic message exists.
  String localized(bool isArabic) =>
      isArabic && messageAr != null && messageAr!.isNotEmpty ? messageAr! : message;

  @override
  String toString() => message;
}
