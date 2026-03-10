import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ErpNextApiService {
  static final ErpNextApiService _instance = ErpNextApiService._internal();
  factory ErpNextApiService() => _instance;
  ErpNextApiService._internal();

  static const String _staticBaseUrl = 'https://volttest.matchprosys.com';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? _apiKey;
  String? _apiSecret;
  String? _sessionCookie;
  Map<String, dynamic>? _currentUser;

  // In-memory cache for server-side type lists
  List<String>? _leaveTypesCache;
  List<String>? _expenseTypesCache;

  String get baseUrl => _staticBaseUrl;
  Map<String, dynamic>? get currentUser => _currentUser;

  Future<void> init() async {
    _apiKey = await _storage.read(key: 'api_key');
    _apiSecret = await _storage.read(key: 'api_secret');
    _sessionCookie = await _storage.read(key: 'session_cookie');
  }

  Future<bool> isLoggedIn() async {
    await init();
    return (_sessionCookie != null || (_apiKey != null && _apiSecret != null));
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$_staticBaseUrl/api/method/login'),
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
      _leaveTypesCache = null;
      _expenseTypesCache = null;
      _currentUser = await getLoggedUser();
      return {'success': true, 'user': _currentUser};
    } else {
      final body = jsonDecode(response.body);
      return {'success': false, 'message': body['message'] ?? 'Login failed'};
    }
  }

  Future<Map<String, dynamic>> loginWithApiKeys(
      String apiKey, String apiSecret) async {
    _apiKey = apiKey;
    _apiSecret = apiSecret;
    await _storage.write(key: 'api_key', value: apiKey);
    await _storage.write(key: 'api_secret', value: apiSecret);
    _leaveTypesCache = null;
    _expenseTypesCache = null;
    try {
      _currentUser = await getLoggedUser();
      return {'success': true, 'user': _currentUser};
    } catch (e) {
      return {'success': false, 'message': 'Invalid API credentials'};
    }
  }

  Future<void> logout() async {
    try {
      await http.post(Uri.parse('$_staticBaseUrl/api/method/logout'),
          headers: _getHeaders());
    } catch (_) {}
    await _storage.deleteAll();
    _apiKey = null;
    _apiSecret = null;
    _sessionCookie = null;
    _currentUser = null;
    _leaveTypesCache = null;
    _expenseTypesCache = null;
  }

  Map<String, String> _getHeaders() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json'
    };
    if (_apiKey != null && _apiSecret != null) {
      headers['Authorization'] = 'token $_apiKey:$_apiSecret';
    }
    if (_sessionCookie != null) headers['Cookie'] = _sessionCookie!;
    return headers;
  }

  Future<dynamic> get(String endpoint, {Map<String, String>? params}) async {
    final uri = Uri.parse('$_staticBaseUrl$endpoint')
        .replace(queryParameters: params);
    final response = await http.get(uri, headers: _getHeaders());
    return _handleResponse(response);
  }

  Future<dynamic> post(String endpoint, {Map<String, dynamic>? body}) async {
    final response = await http.post(Uri.parse('$_staticBaseUrl$endpoint'),
        headers: _getHeaders(),
        body: body != null ? jsonEncode(body) : null);
    return _handleResponse(response);
  }

  Future<dynamic> put(String endpoint, {Map<String, dynamic>? body}) async {
    final response = await http.put(Uri.parse('$_staticBaseUrl$endpoint'),
        headers: _getHeaders(),
        body: body != null ? jsonEncode(body) : null);
    return _handleResponse(response);
  }

  Future<dynamic> delete(String endpoint) async {
    final response = await http.delete(
        Uri.parse('$_staticBaseUrl$endpoint'),
        headers: _getHeaders());
    return _handleResponse(response);
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty
          ? jsonDecode(response.body)
          : {'message': 'Success'};
    } else if (response.statusCode == 401 || response.statusCode == 403) {
      throw ApiException('Session expired. Please login again.',
          statusCode: response.statusCode);
    } else {
      // Extract human-readable error from ERPNext 417 responses
      String msg = 'Request failed';
      if (response.body.isNotEmpty) {
        try {
          final body = jsonDecode(response.body);
          // ERPNext validation errors come in 'exception' field
          final raw = body['exception']?.toString() ??
              body['message']?.toString() ??
              body['exc']?.toString() ?? '';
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
                if (first['message'] != null) msg = first['message'].toString();
              }
            } catch (_) {}
          }
        } catch (_) {}
      }
      throw ApiException(msg, statusCode: response.statusCode);
    }
  }

  Future<Map<String, dynamic>> getLoggedUser() async {
    final res = await get('/api/method/frappe.client.get_list', params: {
      'doctype': 'Employee',
      'filters': '[]',
      'fields': '["name","employee_name","designation","department","company","image","date_of_joining","status"]',
      'limit_page_length': '1',
    });
    final list = res['message'] ?? res['data'] ?? [];
    if ((list as List).isNotEmpty) return list[0];
    final userRes = await get('/api/method/frappe.auth.get_logged_user');
    return {'email': userRes['message']};
  }

  Future<List<dynamic>> getList(String doctype,
      {List<String>? fields,
      List<dynamic>? filters,
      String? orderBy,
      int? limitStart,
      int? limitPageLength}) async {
    final params = <String, String>{'doctype': doctype};
    if (fields != null) params['fields'] = jsonEncode(fields);
    if (filters != null) params['filters'] = jsonEncode(filters);
    if (orderBy != null) params['order_by'] = orderBy;
    if (limitStart != null) params['limit_start'] = limitStart.toString();
    if (limitPageLength != null) {
      params['limit_page_length'] = limitPageLength.toString();
    }
    final res = await get('/api/method/frappe.client.get_list', params: params);
    return res['message'] ?? res['data'] ?? [];
  }

  Future<Map<String, dynamic>> getDoc(String doctype, String name) async {
    final res = await get('/api/resource/$doctype/$name');
    return res['data'] ?? res;
  }

  Future<Map<String, dynamic>> createDoc(
      String doctype, Map<String, dynamic> data) async {
    final res = await post('/api/resource/$doctype', body: data);
    return res['data'] ?? res;
  }

  Future<Map<String, dynamic>> updateDoc(
      String doctype, String name, Map<String, dynamic> data) async {
    final res = await put('/api/resource/$doctype/$name', body: data);
    return res['data'] ?? res;
  }

  Future<Map<String, dynamic>> callMethod(
      String method, Map<String, dynamic> args) async {
    return await post('/api/method/$method', body: args);
  }

  /// Fetch leave types from server (cached per session)
  Future<List<String>> getLeaveTypes() async {
    if (_leaveTypesCache != null) return _leaveTypesCache!;
    final list = await getList('Leave Type',
        fields: ['name'], limitPageLength: 50);
    _leaveTypesCache = list.map((e) => e['name'].toString()).toList();
    return _leaveTypesCache!;
  }

  /// Fetch expense claim types from server (cached per session)
  Future<List<String>> getExpenseClaimTypes() async {
    if (_expenseTypesCache != null) return _expenseTypesCache!;
    final list = await getList('Expense Claim Type',
        fields: ['name'], limitPageLength: 50);
    _expenseTypesCache = list.map((e) => e['name'].toString()).toList();
    return _expenseTypesCache!;
  }

  Future<List<dynamic>> getSalarySlips(String employee,
      {int limit = 12}) async {
    return await getList('Salary Slip',
        fields: ['name', 'posting_date', 'net_pay', 'gross_pay', 'total_deduction', 'status'],
        filters: [['employee', '=', employee]],
        orderBy: 'posting_date desc',
        limitPageLength: limit);
  }

  Future<List<dynamic>> getExpenseClaims(String employee,
      {int limit = 20}) async {
    return await getList('Expense Claim',
        fields: ['name', 'posting_date', 'total_claimed_amount', 'status', 'approval_status', 'expense_type'],
        filters: [['employee', '=', employee]],
        orderBy: 'posting_date desc',
        limitPageLength: limit);
  }

  Future<List<dynamic>> getMyTasks(String employee, {int limit = 20}) async {
    return await getList('Task',
        fields: ['name', 'subject', 'status', 'priority', 'exp_end_date', 'project', 'description'],
        filters: [['_assign', 'like', '%$employee%']],
        orderBy: 'modified desc',
        limitPageLength: limit);
  }

  Future<List<dynamic>> getNotifications({int limit = 20}) async {
    return await getList('Notification Log',
        fields: ['name', 'subject', 'email_content', 'creation', 'read'],
        orderBy: 'creation desc',
        limitPageLength: limit);
  }

  /// Attendance summary for the current month
  Future<Map<String, int>> getAttendanceSummary(String employee) async {
    final now = DateTime.now();
    final monthStart = '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
    final list = await getList('Attendance',
        fields: ['status'],
        filters: [
          ['employee', '=', employee],
          ['attendance_date', '>=', monthStart],
        ],
        limitPageLength: 50);
    final summary = <String, int>{
      'Present': 0, 'Absent': 0, 'On Leave': 0, 'Half Day': 0
    };
    for (final a in list) {
      final s = a['status']?.toString() ?? '';
      summary[s] = (summary[s] ?? 0) + 1;
    }
    return summary;
  }

  String getFileUrl(String fileUrl) {
    if (fileUrl.startsWith('http')) return fileUrl;
    return '$_staticBaseUrl$fileUrl';
  }
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}
