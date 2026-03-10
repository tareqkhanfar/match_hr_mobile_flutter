import 'package:flutter/material.dart';
import '../services/erpnext_api_service.dart';

enum AuthStatus { uninitialized, authenticated, unauthenticated, loading }

class AuthProvider with ChangeNotifier {
  final ErpNextApiService _api = ErpNextApiService();
  AuthStatus _status = AuthStatus.uninitialized;
  Map<String, dynamic>? _employee;
  String? _errorMessage;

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

  Future<void> checkAuth() async {
    final loggedIn = await _api.isLoggedIn();
    if (loggedIn) {
      try {
        _employee = await _api.getLoggedUser();
        _status = AuthStatus.authenticated;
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
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
