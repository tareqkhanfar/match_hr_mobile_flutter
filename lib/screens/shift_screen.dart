import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/erpnext_api_service.dart';
import '../l10n/app_localizations.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';

class ShiftScreen extends StatefulWidget {
  const ShiftScreen({super.key});
  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> {
  final _api = ErpNextApiService();
  bool _loading = true;
  List<dynamic> _shifts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _shifts = await _api.getShifts(context.read<AuthProvider>().employeeId);
    } catch (e) {
      debugPrint('Shifts: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  /// Find the shift where today falls between start_date and end_date.
  Map<String, dynamic>? get _currentShift {
    final today = DateTime.now();
    final todayStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    for (final s in _shifts) {
      final start = s['start_date']?.toString() ?? '';
      final end = s['end_date']?.toString() ?? '';
      if (start.isNotEmpty && end.isNotEmpty) {
        if (todayStr.compareTo(start) >= 0 && todayStr.compareTo(end) <= 0) {
          return s;
        }
      }
    }
    return null;
  }

  String _formatTime(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return '-';
    // Time strings from ERPNext may be "HH:MM:SS" or "HH:MM"
    final parts = timeStr.split(':');
    if (parts.length >= 2) {
      final hour = int.tryParse(parts[0]) ?? 0;
      final minute = parts[1];
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12
          ? hour - 12
          : hour == 0
              ? 12
              : hour;
      return '$displayHour:$minute $period';
    }
    return timeStr;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final current = _currentShift;

    return Scaffold(
      appBar: AppBar(title: Text(l.t('shifts'))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _shifts.isEmpty
                ? EmptyState(
                    icon: Icons.schedule,
                    title: l.t('noShifts'),
                    subtitle: l.t('shiftsWillAppear'))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    children: [
                      // Current / Active Shift
                      if (current != null) ...[
                        SectionHeader(title: l.t('currentShift')),
                        const SizedBox(height: 8),
                        _buildCurrentShiftCard(current, l),
                        const SizedBox(height: 24),
                      ],
                      // All Shifts
                      SectionHeader(title: l.t('shiftSchedule')),
                      const SizedBox(height: 8),
                      ..._shifts.map((s) => _buildShiftCard(s, l,
                          isCurrent: current != null &&
                              s['name'] == current['name'])),
                    ],
                  ),
      ),
    );
  }

  Widget _buildCurrentShiftCard(
      Map<String, dynamic> shift, AppLocalizations l) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient:
            const LinearGradient(colors: [AppTheme.primary, Color(0xFF1A6FB5)]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.access_time_filled,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(shift['shift_type'] ?? l.t('currentShift'),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(l.t('currentShift'),
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13)),
                ]),
          ),
        ]),
        const SizedBox(height: 20),
        // Time range
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12)),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _timeColumn(l.t('startTime'), _formatTime(shift['start_time']),
                Colors.white),
            Container(
                width: 1,
                height: 32,
                color: Colors.white.withValues(alpha: 0.3)),
            _timeColumn(
                l.t('endTime'), _formatTime(shift['end_time']), Colors.white),
          ]),
        ),
        const SizedBox(height: 14),
        // Date range
        Row(children: [
          const Icon(Icons.date_range, color: Colors.white70, size: 16),
          const SizedBox(width: 8),
          Text(
            '${DateHelper.formatDate(shift['start_date'])} → ${DateHelper.formatDate(shift['end_date'])}',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85), fontSize: 13),
          ),
        ]),
      ]),
    );
  }

  Widget _timeColumn(String label, String time, Color color) => Column(
        children: [
          Text(label,
              style: TextStyle(
                  color: color.withValues(alpha: 0.7), fontSize: 11)),
          const SizedBox(height: 4),
          Text(time,
              style: TextStyle(
                  color: color, fontSize: 16, fontWeight: FontWeight.w700)),
        ],
      );

  Widget _buildShiftCard(Map<String, dynamic> shift, AppLocalizations l,
      {bool isCurrent = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isCurrent
                ? AppTheme.primary.withValues(alpha: 0.4)
                : AppTheme.dividerColor),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: isCurrent
                    ? AppTheme.primary.withValues(alpha: 0.1)
                    : AppTheme.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.schedule,
                color: isCurrent ? AppTheme.primary : AppTheme.accent,
                size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(shift['shift_type'] ?? l.t('shiftType'),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                if (isCurrent)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(l.t('currentShift').toUpperCase(),
                        style: const TextStyle(
                            color: AppTheme.primary,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5)),
                  ),
              ]),
              const SizedBox(height: 4),
              Text(
                '${DateHelper.formatDate(shift['start_date'])} → ${DateHelper.formatDate(shift['end_date'])}',
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary),
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(10)),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _shiftTimeItem(
                Icons.login, l.t('startTime'), _formatTime(shift['start_time'])),
            Container(
                width: 1,
                height: 28,
                color: AppTheme.dividerColor),
            _shiftTimeItem(
                Icons.logout, l.t('endTime'), _formatTime(shift['end_time'])),
          ]),
        ),
      ]),
    );
  }

  Widget _shiftTimeItem(IconData icon, String label, String time) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppTheme.textSecondary),
          const SizedBox(width: 6),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 10, color: AppTheme.textSecondary)),
            Text(time,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ],
      );
}
