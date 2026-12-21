import 'package:flutter/material.dart';
import '../services/erpnext_api_service.dart';

enum AuthStatus { uninitialized, authenticated, unauthenticated, loading }

class AuthProvider with ChangeNotifier {
  final ErpNextApiService _api = ErpNextApiService();
  AuthStatus _status = AuthStatus.uninitialized;
  Map<String, dynamic>? _employee;
  String? _errorMessage;
  String? _userEmail;

  String _currency = 'USD';

  AuthStatus get status => _status;
  Map<String, dynamic>? get employee => _employee;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  String get employeeName => _employee?['employee_name'] ?? 'User';
  String get employeeId => _employee?['name'] ?? '';
  String get designation => _employee?['designation'] ?? '';
  String get department => _employee?['department'] ?? '';
  String get company => _employee?['company'] ?? '';
  String? get imageUrl => _employee?['image'];
  String get userEmail => _userEmail ?? '';
  /// Company default currency fetched from ERP (empty string until loaded)
  String get currency => _currency;

  // Fetches default_currency from the company linked to the logged-in employee
  Future<void> _fetchCurrency() async {
    try {
      final companies = await _api.getCompanies(limitPageLength: 1);
      if (companies.isNotEmpty) {
        final c = companies.first['default_currency'] as String?;
        if (c != null && c.isNotEmpty) _currency = c;
      }
    } catch (_) {}
  }

  /// The login response carries the user, not the employee record; screens
  /// need the Employee (its name is the employee id), so read it here.
  Future<void> _loadEmployee() async {
    try {
      final empInfo = await _api.getCurrentEmployeeInfo();
      if ((empInfo['name'] ?? '').toString().isNotEmpty) {
        _employee = empInfo;
      } else if (_employee?['employee'] is Map) {
        _employee = Map<String, dynamic>.from(_employee!['employee'] as Map);
      }
      _userEmail = (empInfo['user_id'] as String?) ?? _userEmail;
    } catch (_) {
      if (_employee?['employee'] is Map) {
        _employee = Map<String, dynamic>.from(_employee!['employee'] as Map);
      }
    }
  }

  Future<void> checkAuth() async {
    final loggedIn = await _api.isLoggedIn();
    if (loggedIn) {
      try {
        _employee = await _api.getLoggedUser();
        _status = AuthStatus.authenticated;
        await _loadEmployee();
        await _fetchCurrency();
      } catch (e) {
        _status = AuthStatus.unauthenticated;
      }
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _api.login(username, password);
      if (result['success'] == true) {
        _employee = result['user'];
        _status = AuthStatus.authenticated;
        await _loadEmployee();
        await _fetchCurrency();
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['message'];
        _status = AuthStatus.unauthenticated;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithApiKeys(String apiKey, String apiSecret) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _api.loginWithApiKeys(apiKey, apiSecret);
      if (result['success'] == true) {
        _employee = result['user'];
        _status = AuthStatus.authenticated;
        await _loadEmployee();
        await _fetchCurrency();
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['message'];
        _status = AuthStatus.unauthenticated;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _api.logout();
    _employee = null;
    _userEmail = null;
    _currency = 'USD';
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
