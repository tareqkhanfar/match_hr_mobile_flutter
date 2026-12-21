import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/theme.dart' show Paper;
import '../widgets/common_widgets.dart';
import '../widgets/paper.dart';
import 'erpnext_api_service.dart';
import 'location_service.dart';

/// Check-in / check-out flow shared by the card and the month screens.
///
/// Location is required for every stamp. A stamp less than one minute after
/// the previous one is refused (accidental double tap).
class CheckinService {
  CheckinService._();

  static final _api = ErpNextApiService();
  static final _location = LocationService();

  static Future<bool> isNfcAvailable() async {
    try {
      return await NfcManager.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  static bool _gapOk(DateTime? last) =>
      last == null ||
      DateTime.now().difference(last).abs() >= const Duration(minutes: 1);

  /// Stamps IN or OUT with the phone's GPS. Returns true when saved.
  static Future<bool> stamp(BuildContext context,
      {required String type, DateTime? lastStamp}) async {
    final l = AppLocalizations.of(context);
    if (!_gapOk(lastStamp)) {
      AppSnackBar.error(context, l.t('tooSoonCheckin'));
      return false;
    }
    if (context.read<SettingsProvider>().confirmCheckin) {
      final ok = await _confirm(context, type);
      if (!ok || !context.mounted) return false;
    }
    return _send(context, type: type, deviceId: 'mobile_app');
  }

  /// Shows the NFC sheet; on a tag, stamps with the tag id as device id.
  static Future<bool> stampWithNfc(BuildContext context,
      {required String type, DateTime? lastStamp}) async {
    final l = AppLocalizations.of(context);
    if (!_gapOk(lastStamp)) {
      AppSnackBar.error(context, l.t('tooSoonCheckin'));
      return false;
    }
    final tagId = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => NfcScanDialog(type: type),
    );
    if (tagId == null || !context.mounted) return false;
    return _send(context, type: type, deviceId: tagId, viaNfc: true);
  }

  static Future<bool> _send(BuildContext context,
      {required String type, required String deviceId, bool viaNfc = false}) async {
    final l = AppLocalizations.of(context);
    final employee = context.read<AuthProvider>().employeeId;
    final pos = await _position(context, l);
    if (pos == null || !context.mounted) return false;
    try {
      await _api.createCheckin(
        employee: employee,
        logType: type,
        time: DateTime.now().toIso8601String(),
        deviceId: deviceId,
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      if (context.mounted) {
        final msg = type == 'IN' ? l.t('checkedInSuccess') : l.t('checkedOutSuccess');
        AppSnackBar.success(context, viaNfc ? '$msg (NFC)' : msg);
      }
      return true;
    } catch (e) {
      if (context.mounted) AppSnackBar.error(context, e);
      return false;
    }
  }

  static Future<bool> _confirm(BuildContext context, String type) async {
    final l = AppLocalizations.of(context);
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(type == 'IN' ? l.t('confirmStampIn') : l.t('confirmStampOut')),
        content: Text(l.t('stampLocationNote')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.t('cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
              child: Text(type == 'IN' ? l.t('stampIn') : l.t('stampOut'))),
        ],
      ),
    );
    return res == true;
  }

  /// GPS fix or null; explains the failure with a fix-it action when there is one.
  static Future<Position?> _position(
      BuildContext context, AppLocalizations l) async {
    try {
      return await _location.getCurrentPosition();
    } on LocationException catch (e) {
      if (!context.mounted) return null;
      switch (e.code) {
        case LocationErrorCode.serviceDisabled:
          _withAction(context, l.t('locationServiceDisabled'), l.t('openSettings'),
              _location.openLocationSettings);
          break;
        case LocationErrorCode.permissionDenied:
          AppSnackBar.error(context, l.t('locationPermissionDenied'));
          break;
        case LocationErrorCode.permissionDeniedForever:
          _withAction(context, l.t('locationPermissionDeniedForever'),
              l.t('openSettings'), _location.openAppSettings);
          break;
        case LocationErrorCode.timeout:
          AppSnackBar.error(context, l.t('locationTimeout'));
          break;
        case LocationErrorCode.unknown:
          AppSnackBar.error(context, l.t('locationRequired'));
          break;
      }
      return null;
    } catch (_) {
      if (context.mounted) AppSnackBar.error(context, l.t('locationRequired'));
      return null;
    }
  }

  static void _withAction(BuildContext context, String message, String action,
      Future<void> Function() onAction) {
    final p = Paper.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: p.reject,
      duration: const Duration(seconds: 6),
      action: SnackBarAction(
          label: action, textColor: Colors.white, onPressed: () => onAction()),
    ));
  }

  /// Opens coordinates in the device's map app, or Google Maps on the web.
  static Future<void> openMap(BuildContext context, double lat, double lng) async {
    final l = AppLocalizations.of(context);
    final geo = Uri.parse('geo:$lat,$lng?q=$lat,$lng');
    final web =
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    try {
      if (await canLaunchUrl(geo)) {
        await launchUrl(geo, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(web, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (context.mounted) AppSnackBar.error(context, l.t('viewOnMap'));
    }
  }
}

/// Waits for an NFC tag. Pops with the tag id, or null when cancelled.
class NfcScanDialog extends StatefulWidget {
  final String type;
  const NfcScanDialog({super.key, required this.type});

  @override
  State<NfcScanDialog> createState() => _NfcScanDialogState();
}

class _NfcScanDialogState extends State<NfcScanDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  bool _scanned = false;
  bool _stopped = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _start();
  }

  @override
  void dispose() {
    _pulse.dispose();
    if (!_stopped) NfcManager.instance.stopSession();
    super.dispose();
  }

  void _start() {
    NfcManager.instance.startSession(
      onDiscovered: (NfcTag tag) async {
        if (_scanned) return;
        _scanned = true;
        var tagId = 'unknown';
        // Android keys first, then the iOS (Core NFC) ones; FeliCa on iOS
        // carries its id as currentIDm.
        for (final tech in const [
          'nfca', 'nfcb', 'nfcf', 'nfcv', 'isodep',
          'mifare', 'iso7816', 'iso15693', 'felica',
        ]) {
          final t = tag.data[tech];
          if (t != null) {
            final raw = t['identifier'] ?? t['currentIDm'];
            if (raw is List && raw.isNotEmpty) {
              tagId = raw
                  .map((b) =>
                      (b as int).toRadixString(16).padLeft(2, '0').toUpperCase())
                  .join(':');
            }
            break;
          }
        }
        if (tagId == 'unknown' && tag.data['ndef'] != null) {
          tagId = 'NDEF-${tag.handle}';
        }
        _stopped = true;
        await NfcManager.instance.stopSession();
        if (mounted) Navigator.of(context).pop(tagId);
      },
      onError: (error) async {
        debugPrint('NFC error: $error');
        if (!_scanned) {
          _stopped = true;
          await NfcManager.instance.stopSession();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final ink = widget.type == 'IN' ? p.print : p.approve;
    final reduce = MediaQuery.of(context).disableAnimations;
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, child) => Opacity(
                opacity: reduce ? 1 : 0.55 + _pulse.value * 0.45, child: child),
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ink, width: 3)),
              child: Center(child: LineIcon(LineIcons.nfc, size: 44, color: ink)),
            ),
          ),
          const SizedBox(height: 20),
          Text(widget.type == 'IN' ? l.t('nfcCheckIn') : l.t('nfcCheckOut'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(l.t('nfcHoldDevice'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: p.muted)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () {
                _stopped = true;
                NfcManager.instance.stopSession();
                Navigator.of(context).pop();
              },
              child: Text(l.t('cancel')),
            ),
          ),
        ]),
      ),
    );
  }
}

