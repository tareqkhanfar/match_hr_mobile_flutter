import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../services/license_service.dart';

// =============================================================================
// License state — drives the app's license gate
// =============================================================================

enum LicenseStatus {
  checking,    // splash / initial check
  notActivated, // no license stored — show activation screen
  active,       // license valid, state = Active
  grace,        // license in grace period — show warning banner
  expired,      // license expired / revoked / suspended
  networkError, // can't reach server — check offline grace
}

class LicenseProvider with ChangeNotifier {
  final LicenseService _svc = LicenseService();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  LicenseStatus _status = LicenseStatus.checking;
  Map<String, dynamic> _licenseData = {};
  String _errorCode = '';
  String _errorMessage = '';
  Timer? _heartbeatTimer;

  // ── Public getters ────────────────────────────────────────────────────────
  LicenseStatus get status => _status;
  Map<String, dynamic> get licenseData => _licenseData;
  String get errorCode => _errorCode;
  String get errorMessage => _errorMessage;

  String get licenseCode => _licenseData['license_code'] ?? '';
  String get boundSiteUrl => _licenseData['bound_site_url'] ?? '';
  String get customerName => _licenseData['customer_name'] ?? '';
  String get applicationTitle => _licenseData['application_title'] ?? '';
  String get validTo => _licenseData['valid_to'] ?? '';
  int get heartbeatMinutes =>
      (_licenseData['heartbeat_interval_minutes'] ?? 60) as int;
  int get allowOfflineDays =>
      (_licenseData['allow_offline_days'] ?? 7) as int;
  bool get isTrial => _licenseData['is_trial'] == true;
  Map<String, dynamic> get metaData {
    final m = _licenseData['meta_data'];
    if (m is Map<String, dynamic>) return m;
    if (m is String) {
      try { return jsonDecode(m) as Map<String, dynamic>; } catch (_) {}
    }
    return {};
  }

  // The URL the ERP API service should use
  String get erpSiteUrl {
    final meta = metaData;
    return (meta['api_url'] as String?) ?? boundSiteUrl;
  }

  // ── Storage keys ──────────────────────────────────────────────────────────
  static const _kLicenseData = 'license_data';
  static const _kDeviceId = 'license_device_id';
  static const _kLastValidation = 'license_last_validation';

  // ── Device metadata ───────────────────────────────────────────────────────
  String _deviceId = '';
  String _deviceModel = '';
  String _osName = '';
  String _osVersion = '';
  String _appVersion = '';

  String get deviceId => _deviceId;

  Future<void> _loadDeviceInfo() async {
    // Try to load persisted device ID first (stable across sessions)
    _deviceId = await _storage.read(key: _kDeviceId) ?? '';

    _appVersion = '1.0.0'; // matches pubspec.yaml version

    final deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final android = await deviceInfo.androidInfo;
      _deviceModel = '${android.manufacturer} ${android.model}';
      _osName = 'Android';
      _osVersion = android.version.release;
      if (_deviceId.isEmpty) _deviceId = android.id;
    } else if (Platform.isIOS) {
      final ios = await deviceInfo.iosInfo;
      _deviceModel = ios.utsname.machine;
      _osName = 'iOS';
      _osVersion = ios.systemVersion;
      if (_deviceId.isEmpty) _deviceId = ios.identifierForVendor ?? '';
    }

    // Persist device ID so it's stable
    if (_deviceId.isNotEmpty) {
      await _storage.write(key: _kDeviceId, value: _deviceId);
    }
  }

  Map<String, dynamic> _devicePayload() => {
    'device_id': _deviceId,
    'device_model': _deviceModel,
    'os_name': _osName,
    'os_version': _osVersion,
    'app_version': _appVersion,
  };

  // ── Initialize — call from splash ────────────────────────────────────────
  Future<void> init() async {
    _status = LicenseStatus.checking;
    notifyListeners();

    await _loadDeviceInfo();

    // Check if we have a stored license
    final stored = await _storage.read(key: _kLicenseData);
    if (stored == null) {
      _status = LicenseStatus.notActivated;
      notifyListeners();
      return;
    }

    try {
      _licenseData = jsonDecode(stored) as Map<String, dynamic>;
    } catch (_) {
      _status = LicenseStatus.notActivated;
      notifyListeners();
      return;
    }

    // Validate with server
    await _validate();
  }

  // ── Activate (first-time) ────────────────────────────────────────────────
  Future<bool> activate(String code) async {
    _status = LicenseStatus.checking;
    _errorCode = '';
    _errorMessage = '';
    notifyListeners();

    await _loadDeviceInfo();

    final result = await _svc.activate(
      licenseCode: code.trim().toUpperCase(),
      appCode: 'HR_MOBILE',
      device: _devicePayload(),
    );

    if (result['success'] == true) {
      _licenseData = (result['data'] as Map<String, dynamic>?) ?? {};
      await _storage.write(
          key: _kLicenseData, value: jsonEncode(_licenseData));
      await _markValidationTime();
      _status = LicenseStatus.active;
      _startHeartbeat();
      notifyListeners();
      return true;
    }

    _errorCode = result['code'] ?? '';
    _errorMessage = result['message'] ?? 'Activation failed';
    _status = LicenseStatus.notActivated;
    notifyListeners();
    return false;
  }

  // ── Validate (every launch) ──────────────────────────────────────────────
  Future<void> _validate() async {
    final result = await _svc.validate(
      licenseCode: licenseCode,
      device: _devicePayload(),
    );

    if (result['success'] == true) {
      // Merge updated fields into stored data
      final serverData = (result['data'] as Map<String, dynamic>?) ?? {};
      _licenseData.addAll(serverData);
      await _storage.write(
          key: _kLicenseData, value: jsonEncode(_licenseData));
      await _markValidationTime();

      final state = serverData['state'] ?? 'Active';
      if (state == 'Grace') {
        _status = LicenseStatus.grace;
      } else {
        _status = LicenseStatus.active;
      }
      _startHeartbeat();
      notifyListeners();
      return;
    }

    // Validation failed — check if we can run offline
    if (result['code'] == 'NETWORK_ERROR') {
      final canOffline = await _checkOfflineGrace();
      if (canOffline) {
        _status = LicenseStatus.active;
        _startHeartbeat();
        notifyListeners();
        return;
      }
    }

    _errorCode = result['code'] ?? '';
    _errorMessage = result['message'] ?? 'License invalid';
    _status = LicenseStatus.expired;
    _stopHeartbeat();
    notifyListeners();
  }

  // ── Heartbeat ────────────────────────────────────────────────────────────
  void _startHeartbeat() {
    _stopHeartbeat();
    final mins = heartbeatMinutes.clamp(1, 1440);
    _heartbeatTimer = Timer.periodic(Duration(minutes: mins), (_) => _doHeartbeat());
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  Future<void> _doHeartbeat() async {
    if (licenseCode.isEmpty) return;

    final result = await _svc.heartbeat(
      licenseCode: licenseCode,
      device: _devicePayload(),
    );

    if (result['success'] == true) {
      await _markValidationTime();
      final state = (result['data'] as Map<String, dynamic>?)?['state'] ?? 'Active';
      final newStatus = state == 'Grace' ? LicenseStatus.grace : LicenseStatus.active;
      if (_status != newStatus) {
        _status = newStatus;
        notifyListeners();
      }
    } else if (result['code'] != 'NETWORK_ERROR') {
      // Server explicitly rejected — license expired/revoked
      _errorCode = result['code'] ?? '';
      _errorMessage = result['message'] ?? 'License invalid';
      _status = LicenseStatus.expired;
      _stopHeartbeat();
      notifyListeners();
    }
    // Network error during heartbeat — ignore, will retry next interval
  }

  // ── Deactivate (user logs out or changes phone) ──────────────────────────
  Future<void> deactivate() async {
    if (licenseCode.isNotEmpty && _deviceId.isNotEmpty) {
      await _svc.deactivate(
        licenseCode: licenseCode,
        deviceId: _deviceId,
      );
    }
    await _clearLicense();
    _status = LicenseStatus.notActivated;
    _stopHeartbeat();
    notifyListeners();
  }

  // ── Offline grace logic ──────────────────────────────────────────────────
  Future<void> _markValidationTime() async {
    await _storage.write(
      key: _kLastValidation,
      value: DateTime.now().toIso8601String(),
    );
  }

  Future<bool> _checkOfflineGrace() async {
    final lastStr = await _storage.read(key: _kLastValidation);
    if (lastStr == null) return false;
    try {
      final last = DateTime.parse(lastStr);
      final diff = DateTime.now().difference(last).inDays;
      return diff <= allowOfflineDays;
    } catch (_) {
      return false;
    }
  }

  Future<void> _clearLicense() async {
    _licenseData = {};
    _errorCode = '';
    _errorMessage = '';
    await _storage.delete(key: _kLicenseData);
    await _storage.delete(key: _kLastValidation);
  }

  @override
  void dispose() {
    _stopHeartbeat();
    super.dispose();
  }
}
