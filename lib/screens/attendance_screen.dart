import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../services/location_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _api = ErpNextApiService();
  final _location = LocationService();
  bool _loading = true, _checking = false;
  bool _nfcAvailable = false;

  List<dynamic> _log = [];
  List<dynamic> _checkins = [];
  Map<String, dynamic>? _today;

  // Date range — default: current month
  late DateTime _fromDate;
  late DateTime _toDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _fromDate = DateTime(now.year, now.month, 1);
    _toDate = now;
    _checkNfc();
    _load();
  }

  Future<void> _checkNfc() async {
    final available = await NfcManager.instance.isAvailable();
    if (mounted) setState(() => _nfcAvailable = available);
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final eid = context.read<AuthProvider>().employeeId;
      final today = DateTime.now().toIso8601String().split('T')[0];
      final fromStr = _fmtDate(_fromDate);
      final toStr = _fmtDate(_toDate);

      final results = await Future.wait([
        _api.getList('Attendance',
            fields: ['name', 'status', 'attendance_date', 'working_hours',
                     'late_entry', 'early_exit', 'shift'],
            filters: [
              ['employee', '=', eid],
              ['attendance_date', '=', today]
            ],
            limitPageLength: 1),
        _api.getList('Attendance',
            fields: ['name', 'status', 'attendance_date', 'working_hours',
                     'late_entry', 'early_exit', 'shift'],
            filters: [
              ['employee', '=', eid],
              ['attendance_date', '>=', fromStr],
              ['attendance_date', '<=', toStr],
            ],
            orderBy: 'attendance_date desc',
            limitPageLength: 100),
        _api.getCheckinLogs(eid, fromDate: today).catchError((_) => <dynamic>[]),
      ]);
      final todayList = results[0];
      _today = todayList.isNotEmpty ? todayList[0] : null;
      _log = results[1];
      _checkins = results[2];
    } catch (e) {
      debugPrint('Attendance: $e');
      if (mounted) AppSnackBar.error(context, e);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(DateTime.now().year - 3),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _fromDate, end: _toDate),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppTheme.primary,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: AppTheme.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _fromDate = picked.start;
        _toDate = picked.end;
      });
      _load();
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get _rangeLabel {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    if (_fromDate.year == _toDate.year && _fromDate.month == _toDate.month) {
      return '${_fromDate.day} – ${_toDate.day} ${months[_toDate.month - 1]} ${_toDate.year}';
    }
    return '${_fromDate.day} ${months[_fromDate.month-1]} – ${_toDate.day} ${months[_toDate.month-1]} ${_toDate.year}';
  }

  // ── Summary counts from _log ──────────────────────────────────────────────
  int get _presentCount => _log.where((r) => r['status'] == 'Present').length;
  int get _absentCount  => _log.where((r) => r['status'] == 'Absent').length;
  int get _halfDayCount => _log.where((r) => r['status'] == 'Half Day').length;
  int get _leaveCount   => _log.where((r) => r['status'] == 'On Leave').length;

  /// Returns the most recent checkin DateTime for today, or null.
  DateTime? get _lastCheckinTime {
    for (final c in _checkins) {
      final t = c['time'] != null ? DateTime.tryParse(c['time'].toString()) : null;
      if (t != null) return t; // _checkins is ordered by time desc
    }
    return null;
  }

  /// Flutter-only guard: require at least 1 minute since the last check-in/out
  /// so an accidental double-tap doesn't create a bogus record.
  /// Returns true if the action is allowed.
  bool _minGapOk() {
    final last = _lastCheckinTime;
    if (last == null) return true;
    return DateTime.now().difference(last).abs() >= const Duration(minutes: 1);
  }

  /// Fetches GPS coordinates. Location is REQUIRED — on failure this shows a
  /// localized message (with an "Open Settings" action where useful) and
  /// returns null so the caller aborts the check-in/out.
  Future<Position?> _getLocationOrThrow(AppLocalizations l) async {
    try {
      return await _location.getCurrentPosition();
    } on LocationException catch (e) {
      if (!mounted) return null;
      switch (e.code) {
        case LocationErrorCode.serviceDisabled:
          _showLocationError(l.t('locationServiceDisabled'),
              actionLabel: l.t('openSettings'),
              onAction: _location.openLocationSettings);
          break;
        case LocationErrorCode.permissionDenied:
          AppSnackBar.error(context, l.t('locationPermissionDenied'));
          break;
        case LocationErrorCode.permissionDeniedForever:
          _showLocationError(l.t('locationPermissionDeniedForever'),
              actionLabel: l.t('openSettings'),
              onAction: _location.openAppSettings);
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
      if (mounted) AppSnackBar.error(context, l.t('locationRequired'));
      return null;
    }
  }

  void _showLocationError(String message,
      {required String actionLabel, required Future<void> Function() onAction}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: const TextStyle(fontSize: 13)),
      backgroundColor: AppTheme.error,
      duration: const Duration(seconds: 6),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(12),
      action: SnackBarAction(
        label: actionLabel,
        textColor: Colors.white,
        onPressed: () => onAction(),
      ),
    ));
  }

  /// Opens the coordinates in the device's map app (or Google Maps on the web).
  Future<void> _openMap(double lat, double lng) async {
    final l = AppLocalizations.of(context);
    // Prefer the native geo: intent; fall back to a Google Maps URL.
    final geoUri = Uri.parse('geo:$lat,$lng?q=$lat,$lng');
    final webUri =
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    try {
      if (await canLaunchUrl(geoUri)) {
        await launchUrl(geoUri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (mounted) AppSnackBar.error(context, l.t('viewOnMap'));
    }
  }

  Future<void> _checkin(String type) async {
    final l = AppLocalizations.of(context);

    // 1-minute minimum gap between checkin/checkout (accidental double-tap guard)
    if (!_minGapOk()) {
      AppSnackBar.error(context, l.t('tooSoonCheckin'));
      return;
    }

    final employeeId = context.read<AuthProvider>().employeeId;
    setState(() => _checking = true);
    try {
      // Location is required — abort if we can't get a fix.
      final pos = await _getLocationOrThrow(l);
      if (pos == null) {
        if (mounted) setState(() => _checking = false);
        return;
      }

      await _api.createCheckin(
        employee: employeeId,
        logType: type,
        time: DateTime.now().toIso8601String(),
        deviceId: 'mobile_app',
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      if (mounted) {
        AppSnackBar.success(
            context, type == 'IN' ? l.t('checkedInSuccess') : l.t('checkedOutSuccess'));
        _load();
      }
    } catch (e) {
      if (mounted) AppSnackBar.error(context, e);
    }
    if (mounted) setState(() => _checking = false);
  }

  void _startNfcCheckin(String type) {
    final l = AppLocalizations.of(context);

    // 1-minute minimum gap between checkin/checkout (accidental double-tap guard)
    if (!_minGapOk()) {
      AppSnackBar.error(context, l.t('tooSoonCheckin'));
      return;
    }

    final employeeId = context.read<AuthProvider>().employeeId;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _NfcScanDialog(
        type: type,
        onTagScanned: (String tagId) async {
          Navigator.of(ctx).pop();
          setState(() => _checking = true);
          try {
            // Location is required — abort if we can't get a fix.
            final pos = await _getLocationOrThrow(l);
            if (pos == null) {
              if (mounted) setState(() => _checking = false);
              return;
            }
            await _api.createCheckin(
              employee: employeeId,
              logType: type,
              time: DateTime.now().toIso8601String(),
              deviceId: tagId,
              latitude: pos.latitude,
              longitude: pos.longitude,
            );
            if (mounted) {
              AppSnackBar.success(
                context,
                '${type == 'IN' ? l.t('checkedInSuccess') : l.t('checkedOutSuccess')} (NFC: $tagId)',
              );
              _load();
            }
          } catch (e) {
            if (mounted) AppSnackBar.error(context, e);
          }
          if (mounted) setState(() => _checking = false);
        },
        onCancel: () {
          NfcManager.instance.stopSession();
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: Text(l.t('attendance')),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Today hero card ─────────────────────────────────────────────
            _buildTodayCard(l),
            const SizedBox(height: 16),

            // ── Checkin timeline ────────────────────────────────────────────
            if (!_loading && _checkins.isNotEmpty) ...[
              _buildCheckinTimeline(l),
              const SizedBox(height: 16),
            ],

            // ── Date range + summary stats ───────────────────────────────────
            _buildRangeHeader(l),
            const SizedBox(height: 10),
            if (!_loading) _buildSummaryStats(l),
            const SizedBox(height: 14),

            // ── Attendance list ──────────────────────────────────────────────
            if (_loading)
              const Center(
                  child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: CircularProgressIndicator()))
            else if (_log.isEmpty)
              EmptyState(
                  icon: Icons.event_busy,
                  title: l.t('noRecords'),
                  subtitle: l.t('attendanceRecordsHere'))
            else
              ..._log.map((r) => _AttendanceRow(record: r, l: l)),

            const SizedBox(height: 80),
          ]),
        ),
      ),
    );
  }

  // ── Today Card ────────────────────────────────────────────────────────────
  Widget _buildTodayCard(AppLocalizations l) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.primaryDark, AppTheme.primary]),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.t('today'),
                style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.7))),
            const SizedBox(height: 2),
            Text(DateHelper.formatDate(DateTime.now().toIso8601String().split('T')[0]),
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
          ]),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20)),
            child: Text(
                _today != null
                    ? l.localizeStatus(_today!['status'])
                    : l.t('notMarked'),
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ]),
        const SizedBox(height: 20),
        // Manual check-in/out
        Row(children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _checking ? null : () => _checkin('IN'),
              icon: _checking
                  ? const SizedBox(
                      width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary))
                  : const Icon(Icons.login_rounded, size: 18),
              label: Text(l.t('checkInBtn')),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _checking ? null : () => _checkin('OUT'),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text(l.t('checkOutBtn')),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            ),
          ),
        ]),
        // NFC row
        if (_nfcAvailable) ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _checking ? null : () => _startNfcCheckin('IN'),
                icon: const Icon(Icons.nfc_rounded, size: 18),
                label: Text(l.t('nfcCheckIn'),
                    style: const TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _checking ? null : () => _startNfcCheckin('OUT'),
                icon: const Icon(Icons.nfc_rounded, size: 18),
                label: Text(l.t('nfcCheckOut'),
                    style: const TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              ),
            ),
          ]),
        ],
      ]),
    );
  }

  // ── Checkin Timeline ──────────────────────────────────────────────────────
  Widget _buildCheckinTimeline(AppLocalizations l) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.dividerColor),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.timeline_rounded, size: 16, color: AppTheme.primary),
          const SizedBox(width: 6),
          Text(l.t('checkinLogs'),
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        ]),
        const SizedBox(height: 14),
        ...List.generate(_checkins.length, (i) {
          final c = _checkins[i];
          final isIn = c['log_type'] == 'IN';
          final color = isIn ? AppTheme.success : AppTheme.accentOrange;
          final time = c['time'] != null ? DateTime.tryParse(c['time']) : null;
          final timeStr = time != null
              ? '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
              : '-';

          // Location (if captured at check-in/out)
          final lat = (c['latitude'] as num?)?.toDouble();
          final lng = (c['longitude'] as num?)?.toDouble();
          final hasLocation = lat != null && lng != null && (lat != 0 || lng != 0);

          // Calculate duration to next entry
          String? duration;
          if (i + 1 < _checkins.length) {
            final next = _checkins[i + 1];
            final t1 = c['time'] != null ? DateTime.tryParse(c['time']) : null;
            final t2 = next['time'] != null ? DateTime.tryParse(next['time']) : null;
            if (t1 != null && t2 != null) {
              final diff = t2.difference(t1);
              final h = diff.inHours;
              final m = diff.inMinutes % 60;
              duration = h > 0 ? '${h}h ${m}m' : '${m}m';
            }
          }

          return IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Timeline line + dot
              SizedBox(
                width: 32,
                child: Column(children: [
                  Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 2)),
                    child: Icon(
                        isIn ? Icons.login_rounded : Icons.logout_rounded,
                        color: color, size: 13),
                  ),
                  if (i < _checkins.length - 1)
                    Expanded(
                      child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          decoration: BoxDecoration(
                              color: AppTheme.dividerColor,
                              borderRadius: BorderRadius.circular(1))),
                    ),
                ]),
              ),
              const SizedBox(width: 10),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(isIn ? l.t('checkInBtn') : l.t('checkOutBtn'),
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700, color: color)),
                        if (duration != null)
                          Text(duration,
                              style: const TextStyle(
                                  fontSize: 11, color: AppTheme.textSecondary)),
                        if (hasLocation) ...[
                          const SizedBox(height: 3),
                          InkWell(
                            onTap: () => _openMap(lat, lng),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.location_on_rounded,
                                  size: 12, color: AppTheme.primary),
                              const SizedBox(width: 3),
                              Text(l.t('viewOnMap'),
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.primary,
                                      decoration: TextDecoration.underline)),
                            ]),
                          ),
                        ],
                      ]),
                    ),
                    Text(timeStr,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary)),
                  ]),
                ),
              ),
            ]),
          );
        }),
      ]),
    );
  }

  // ── Range Header ──────────────────────────────────────────────────────────
  Widget _buildRangeHeader(AppLocalizations l) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(l.t('thisMonth'),
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
      GestureDetector(
        onTap: _pickDateRange,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.date_range_rounded, size: 14, color: AppTheme.primary),
            const SizedBox(width: 5),
            Text(_rangeLabel,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primary)),
            const SizedBox(width: 3),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: AppTheme.primary),
          ]),
        ),
      ),
    ]);
  }

  // ── Summary Stats Row ─────────────────────────────────────────────────────
  Widget _buildSummaryStats(AppLocalizations l) {
    return Row(children: [
      _statTile(Icons.check_circle_rounded, l.t('present'),
          _presentCount, AppTheme.success),
      const SizedBox(width: 8),
      _statTile(Icons.cancel_rounded, l.t('absent'),
          _absentCount, AppTheme.error),
      const SizedBox(width: 8),
      _statTile(Icons.timelapse_rounded, l.t('halfDay'),
          _halfDayCount, AppTheme.warning),
      const SizedBox(width: 8),
      _statTile(Icons.beach_access_rounded, l.t('onLeave'),
          _leaveCount, AppTheme.primary),
    ]);
  }

  Widget _statTile(IconData icon, String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.2)),
            boxShadow: [
              BoxShadow(
                  color: color.withValues(alpha: 0.07),
                  blurRadius: 8,
                  offset: const Offset(0, 2))
            ]),
        child: Column(children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 5),
          Text('$count',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          Text(label,
              style: const TextStyle(fontSize: 9, color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

// =============================================================================
// Attendance Row
// =============================================================================
class _AttendanceRow extends StatelessWidget {
  final dynamic record;
  final AppLocalizations l;
  const _AttendanceRow({required this.record, required this.l});

  @override
  Widget build(BuildContext context) {
    final status = record['status']?.toString() ?? '';
    final color = AppTheme.getStatusColor(status);
    final working = (record['working_hours'] as num?)?.toDouble() ?? 0;
    final isLate = record['late_entry'] == 1 || record['late_entry'] == true;
    final isEarly = record['early_exit'] == 1 || record['early_exit'] == true;
    final shift = record['shift']?.toString();

    DateTime? dt;
    try { dt = DateTime.parse(record['attendance_date'].toString()); } catch (_) {}

    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.dividerColor),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 6,
                offset: const Offset(0, 2))
          ]),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          // Date badge
          Container(
            width: 46, height: 52,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(dt != null ? '${dt.day}' : '-',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: color)),
              if (dt != null)
                Text(months[dt.month - 1],
                    style: TextStyle(fontSize: 9, color: color, fontWeight: FontWeight.w600)),
            ]),
          ),
          const SizedBox(width: 13),
          // Content
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(DateHelper.formatDate(record['attendance_date']?.toString()),
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              if (shift != null && shift.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(shift,
                    style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    overflow: TextOverflow.ellipsis),
              ],
              if (isLate || isEarly) ...[
                const SizedBox(height: 4),
                Row(children: [
                  if (isLate)
                    _badge(l.t('lateEntry'), Icons.schedule_rounded, AppTheme.warning),
                  if (isLate && isEarly) const SizedBox(width: 6),
                  if (isEarly)
                    _badge(l.t('earlyExit'), Icons.exit_to_app_rounded, AppTheme.accentOrange),
                ]),
              ],
            ]),
          ),
          const SizedBox(width: 10),
          // Right side
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            StatusBadge(status: status, localizedLabel: l.localizeStatus(status), fontSize: 10),
            if (working > 0) ...[
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.timer_rounded, size: 12, color: AppTheme.textSecondary),
                const SizedBox(width: 3),
                Text('${working.toStringAsFixed(1)}h',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary)),
              ]),
            ],
          ]),
        ]),
      ),
    );
  }

  Widget _badge(String text, IconData icon, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 10, color: color),
      const SizedBox(width: 3),
      Text(text, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color)),
    ]),
  );
}

// =============================================================================
// NFC Scan Dialog (unchanged logic, improved look)
// =============================================================================
class _NfcScanDialog extends StatefulWidget {
  final String type;
  final Future<void> Function(String tagId) onTagScanned;
  final VoidCallback onCancel;
  const _NfcScanDialog({
    required this.type,
    required this.onTagScanned,
    required this.onCancel,
  });
  @override
  State<_NfcScanDialog> createState() => _NfcScanDialogState();
}

class _NfcScanDialogState extends State<_NfcScanDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  bool _scanned = false;
  bool _sessionStopped = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);
    _startNfcSession();
  }

  @override
  void dispose() {
    _pulse.dispose();
    // Only stop if the session wasn't already stopped after tag scan
    if (!_sessionStopped) {
      NfcManager.instance.stopSession();
    }
    super.dispose();
  }

  void _startNfcSession() {
    NfcManager.instance.startSession(
      onDiscovered: (NfcTag tag) async {
        if (_scanned) return;
        _scanned = true;

        // Extract tag UID from whichever NFC tech is present
        String tagId = 'unknown';
        final techs = ['nfca', 'nfcb', 'nfcf', 'nfcv', 'isodep'];
        for (final tech in techs) {
          final t = tag.data[tech];
          if (t != null) {
            final raw = t['identifier'];
            if (raw is List && raw.isNotEmpty) {
              tagId = raw
                  .map((b) => (b as int).toRadixString(16).padLeft(2, '0').toUpperCase())
                  .join(':');
            }
            break;
          }
        }
        // Fallback to NDEF handle
        if (tagId == 'unknown' && tag.data['ndef'] != null) {
          tagId = 'NDEF-${tag.handle}';
        }

        debugPrint('NFC tag scanned: $tagId');

        // Stop session first so Android releases the NFC stack,
        // then fire the callback on the main thread
        _sessionStopped = true;
        await NfcManager.instance.stopSession();
        await widget.onTagScanned(tagId);
      },
      onError: (error) async {
        debugPrint('NFC Error: $error');
        if (!_scanned) {
          _sessionStopped = true;
          await NfcManager.instance.stopSession();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isIn = widget.type == 'IN';
    final color = isIn ? AppTheme.success : AppTheme.accentOrange;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, __) {
              final scale = 1.0 + _pulse.value * 0.08;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.1 + _pulse.value * 0.1),
                      border: Border.all(
                          color: color.withValues(alpha: 0.3 + _pulse.value * 0.2),
                          width: 2)),
                  child: Icon(Icons.nfc_rounded, size: 48, color: color),
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          Text(isIn ? l.t('nfcCheckIn') : l.t('nfcCheckOut'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(l.t('nfcHoldDevice'),
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: widget.onCancel,
              style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12)),
              child: Text(l.t('cancel'),
                  style: const TextStyle(
                      fontSize: 15, color: AppTheme.textSecondary)),
            ),
          ),
        ]),
      ),
    );
  }
}
