import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

// =============================================================================
// License Service — talks to the Match License server (big3.matchprosys.com)
// Handles: activate, validate, heartbeat, deactivate
// All responses: {success, code, message, data}
// =============================================================================

class LicenseService {
  static final LicenseService _instance = LicenseService._internal();
  factory LicenseService() => _instance;
  LicenseService._internal();

  static const String _licenseServerUrl = 'https://big3.matchprosys.com';
  static const String _basePath =
      '/api/method/match_license.match_license.api.license';

  // ── Activate (first-time registration) ────────────────────────────────────
  Future<Map<String, dynamic>> activate({
    required String licenseCode,
    required String appCode,
    String? siteUrl,
    String? erpCopy,
    required Map<String, dynamic> device,
  }) async {
    return _post('$_basePath.activate', {
      'license_code': licenseCode,
      'app_code': appCode,
      if (siteUrl != null) 'site_url': siteUrl,
      if (erpCopy != null) 'erp_copy': erpCopy,
      'device': device,
    });
  }

  // ── Validate (every app launch) ───────────────────────────────────────────
  Future<Map<String, dynamic>> validate({
    required String licenseCode,
    required Map<String, dynamic> device,
  }) async {
    return _post('$_basePath.validate', {
      'license_code': licenseCode,
      'device': device,
    });
  }

  // ── Heartbeat (background check-in) ──────────────────────────────────────
  Future<Map<String, dynamic>> heartbeat({
    required String licenseCode,
    required Map<String, dynamic> device,
  }) async {
    return _post('$_basePath.heartbeat', {
      'license_code': licenseCode,
      'device': device,
    });
  }

  // ── Deactivate (release device binding) ───────────────────────────────────
  Future<Map<String, dynamic>> deactivate({
    required String licenseCode,
    required String deviceId,
  }) async {
    return _post('$_basePath.deactivate', {
      'license_code': licenseCode,
      'device': {'device_id': deviceId},
    });
  }

  // ── Internal HTTP helper ──────────────────────────────────────────────────
  Future<Map<String, dynamic>> _post(
      String endpoint, Map<String, dynamic> body) async {
    final uri = Uri.parse('$_licenseServerUrl$endpoint');
    _log('POST', uri.toString(), body);

    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      _log('RESPONSE', '${response.statusCode}', null);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        // Frappe wraps in {"message": {...}}
        final payload = json['message'] ?? json;
        return {
          'success': payload['success'] == true,
          'code': payload['code'] ?? '',
          'message': payload['message'] ?? '',
          'data': payload['data'] ?? {},
        };
      }

      // Non-200 — try parsing body for error info
      try {
        final json = jsonDecode(response.body);
        final payload = json['message'] ?? json;
        return {
          'success': false,
          'code': payload['code'] ?? 'HTTP_${response.statusCode}',
          'message': payload['message'] ?? 'Server error (${response.statusCode})',
          'data': payload['data'] ?? {},
        };
      } catch (_) {
        return {
          'success': false,
          'code': 'HTTP_${response.statusCode}',
          'message': 'Server error (${response.statusCode})',
          'data': {},
        };
      }
    } catch (e) {
      _log('ERROR', e.toString(), null);
      return {
        'success': false,
        'code': 'NETWORK_ERROR',
        'message': e.toString(),
        'data': {},
      };
    }
  }

  void _log(String label, String detail, Map<String, dynamic>? body) {
    if (kDebugMode) {
      debugPrint('┌─── LICENSE $label ───');
      debugPrint('│ $detail');
      if (body != null) debugPrint('│ BODY: ${jsonEncode(body)}');
      debugPrint('└─────────────────────');
    }
  }
}
