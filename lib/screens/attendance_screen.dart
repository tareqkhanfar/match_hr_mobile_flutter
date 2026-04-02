import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:nfc_manager/nfc_manager.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _api = ErpNextApiService();
  bool _loading = true, _checking = false;
  bool _nfcAvailable = false;
  List<dynamic> _log = [];
  List<dynamic> _checkins = [];
  Map<String, dynamic>? _today;

  @override
  void initState() {
    super.initState();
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
      final now = DateTime.now();
      final monthStart =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
      final results = await Future.wait([
        _api.getList('Attendance',
            fields: ['name', 'status', 'attendance_date', 'working_hours', 'late_entry', 'early_exit', 'shift'],
            filters: [
              ['employee', '=', eid],
              ['attendance_date', '=', today]
            ],
            limitPageLength: 1),
        _api.getList('Attendance',
            fields: ['name', 'status', 'attendance_date', 'working_hours', 'late_entry', 'early_exit', 'shift'],
            filters: [
              ['employee', '=', eid],
              ['attendance_date', '>=', monthStart]
            ],
            orderBy: 'attendance_date desc',
            limitPageLength: 31),
        _api.getCheckinLogs(eid, fromDate: today).catchError((_) => <dynamic>[]),
      ]);
      final todayList = results[0];
      _today = todayList.isNotEmpty ? todayList[0] : null;
      _log = results[1];
      _checkins = results[2];
    } catch (e) {
      debugPrint('Attendance: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _checkin(String type) async {
    final l = AppLocalizations.of(context);
    setState(() => _checking = true);
    try {
      await _api.createDoc('Employee Checkin', {
        'employee': context.read<AuthProvider>().employeeId,
        'log_type': type,
        'time': DateTime.now().toIso8601String()
      });
      if (mounted) {
        AppSnackBar.success(context, type == 'IN' ? l.t('checkedInSuccess') : l.t('checkedOutSuccess'));
        _load();
      }
    } catch (e) {
      if (mounted) AppSnackBar.error(context, e);
    }
    if (mounted) setState(() => _checking = false);
  }

  /// Show NFC scan dialog, read tag, then check-in/out.
  void _startNfcCheckin(String type) {
    final l = AppLocalizations.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _NfcScanDialog(
        type: type,
        onTagScanned: (String tagId) async {
          Navigator.of(ctx).pop();
          setState(() => _checking = true);
          try {
            await _api.createCheckin(
              employee: context.read<AuthProvider>().employeeId,
              logType: type,
              time: DateTime.now().toIso8601String(),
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
      appBar: AppBar(
          title: Text(l.t('attendance')), automaticallyImplyLeading: false),
      body: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Today card ───────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppTheme.primary, Color(0xFF1A6FB5)]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8))
                  ]),
              child: Column(children: [
                Text(l.t('today'),
                    style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.7))),
                const SizedBox(height: 4),
                Text(
                    DateHelper.formatDate(
                        DateTime.now().toIso8601String().split('T')[0]),
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(
                      _today != null
                          ? l.localizeStatus(_today!['status'])
                          : l.t('notMarked'),
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
                const SizedBox(height: 24),
                // ── Manual check-in/out buttons ──────────────────────
                Row(children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _checking ? null : () => _checkin('IN'),
                      icon: _checking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.login_rounded, size: 20),
                      label: Text(l.t('checkInBtn')),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _checking ? null : () => _checkin('OUT'),
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: Text(l.t('checkOutBtn')),
                      style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.2),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14))),
                    ),
                  ),
                ]),
                // ── NFC check-in/out buttons ─────────────────────────
                if (_nfcAvailable) ...[
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _checking ? null : () => _startNfcCheckin('IN'),
                        icon: const Icon(Icons.nfc_rounded, size: 20),
                        label: Text(l.t('nfcCheckIn')),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14))),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _checking ? null : () => _startNfcCheckin('OUT'),
                        icon: const Icon(Icons.nfc_rounded, size: 20),
                        label: Text(l.t('nfcCheckOut')),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14))),
                      ),
                    ),
                  ]),
                ],
              ]),
            ),
            // ── Checkin logs ─────────────────────────────────────────────
            if (!_loading && _checkins.isNotEmpty) ...[
              const SizedBox(height: 20),
              SectionHeader(title: l.t('checkinLogs')),
              ...List.generate(_checkins.length, (i) {
                final c = _checkins[i];
                final isIn = c['log_type'] == 'IN';
                final time = c['time'] != null
                    ? DateTime.tryParse(c['time'])
                    : null;
                final timeStr = time != null
                    ? '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
                    : '-';
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.dividerColor)),
                  child: Row(children: [
                    Icon(isIn ? Icons.login_rounded : Icons.logout_rounded,
                        color: isIn ? AppTheme.success : AppTheme.accentOrange, size: 20),
                    const SizedBox(width: 12),
                    Text(isIn ? l.t('checkInBtn') : l.t('checkOutBtn'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(timeStr,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                  ]),
                );
              }),
            ],
            // ── This month attendance ────────────────────────────────────
            const SizedBox(height: 24),
            SectionHeader(title: l.t('thisMonth')),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_log.isEmpty)
              EmptyState(
                  icon: Icons.event_busy,
                  title: l.t('noRecords'),
                  subtitle: l.t('attendanceRecordsHere'))
            else
              ...List.generate(_log.length, (i) {
                final r = _log[i];
                final status = r['status'] ?? 'Unknown';
                final color = AppTheme.getStatusColor(status);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.dividerColor)),
                  child: Row(children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12)),
                      child: Center(
                          child: Text(
                              r['attendance_date'] != null
                                  ? DateTime.parse(r['attendance_date'])
                                      .day
                                      .toString()
                                  : '-',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: color))),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateHelper.formatDate(r['attendance_date']),
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600)),
                          ]),
                    ),
                    StatusBadge(
                        status: status,
                        localizedLabel: l.localizeStatus(status)),
                  ]),
                );
              }),
            const SizedBox(height: 80),
          ]),
        ),
      ),
    );
  }
}

// =============================================================================
// NFC Scan Dialog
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

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _startNfcSession();
  }

  @override
  void dispose() {
    _pulse.dispose();
    NfcManager.instance.stopSession();
    super.dispose();
  }

  void _startNfcSession() {
    NfcManager.instance.startSession(
      onDiscovered: (NfcTag tag) async {
        if (_scanned) return;
        _scanned = true;

        // Extract tag ID from available tech
        String tagId = 'unknown';
        final nfcA = tag.data['nfca'];
        final nfcB = tag.data['nfcb'];
        final nfcF = tag.data['nfcf'];
        final nfcV = tag.data['nfcv'];
        final isoDep = tag.data['isodep'];
        final ndef = tag.data['ndef'];

        // Try to get identifier from various NFC tech types
        List<int>? identifier;
        if (nfcA != null) {
          identifier = (nfcA['identifier'] as List?)?.cast<int>();
        } else if (nfcB != null) {
          identifier = (nfcB['identifier'] as List?)?.cast<int>();
        } else if (nfcF != null) {
          identifier = (nfcF['identifier'] as List?)?.cast<int>();
        } else if (nfcV != null) {
          identifier = (nfcV['identifier'] as List?)?.cast<int>();
        } else if (isoDep != null) {
          identifier = (isoDep['identifier'] as List?)?.cast<int>();
        }

        if (identifier != null && identifier.isNotEmpty) {
          tagId = identifier
              .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
              .join(':');
        } else if (ndef != null) {
          tagId = 'NDEF-${tag.handle}';
        }

        await NfcManager.instance.stopSession();
        widget.onTagScanned(tagId);
      },
      onError: (error) async {
        debugPrint('NFC Error: $error');
        await NfcManager.instance.stopSession();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isIn = widget.type == 'IN';
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 8),
        AnimatedBuilder(
          animation: _pulse,
          builder: (_, __) => Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (isIn ? AppTheme.success : AppTheme.accentOrange)
                  .withValues(alpha: 0.1 + _pulse.value * 0.15),
            ),
            child: Icon(
              Icons.nfc_rounded,
              size: 48,
              color: isIn ? AppTheme.success : AppTheme.accentOrange,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          isIn ? l.t('nfcCheckIn') : l.t('nfcCheckOut'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          l.t('nfcHoldDevice'),
          style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: widget.onCancel,
            child: Text(l.t('cancel'),
                style: const TextStyle(fontSize: 15, color: AppTheme.textSecondary)),
          ),
        ),
      ]),
    );
  }
}
