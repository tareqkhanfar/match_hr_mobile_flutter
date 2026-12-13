import 'package:flutter/material.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import 'paper.dart';

/// Document status as a rubber stamp (see DESIGN.md: statuses are stamps).
class StatusBadge extends StatelessWidget {
  final String status;
  final String? localizedLabel;
  final double fontSize;
  const StatusBadge(
      {super.key, required this.status, this.localizedLabel, this.fontSize = 12});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final color = _ink(p, status);
    return InkStamp(localizedLabel ?? status,
        color: color, tilt: inkTilt(status, max: 4), fontSize: fontSize);
  }

  static Color _ink(PaperColors p, String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'completed':
      case 'present':
      case 'paid':
      case 'claimed':
        return p.approve;
      case 'rejected':
      case 'absent':
      case 'overdue':
      case 'on leave':
        return p.reject;
      case 'pending':
      case 'open':
      case 'pending approval':
      case 'draft':
      case 'unpaid':
      case 'half day':
        return p.pending;
      case 'submitted':
      case 'working':
        return p.print;
      case 'cancelled':
        return p.faint;
      default:
        return p.muted;
    }
  }
}

/// Figure with a printed label, on a sheet.
class InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color? iconColor;
  final VoidCallback? onTap;
  const InfoCard(
      {super.key,
      required this.icon,
      required this.title,
      required this.value,
      this.iconColor,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return InkWell(
      onTap: onTap,
      child: PaperSheet(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PrintLabel(title, size: 12),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: StampText(value, size: 22, color: iconColor ?? p.stamp),
          ),
        ]),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onAction;
  const SectionHeader(
      {super.key, required this.title, this.actionText, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: SectionTitle(title,
          trailing: actionText == null
              ? null
              : TextButton(onPressed: onAction, child: Text(actionText!))),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: PaperSheet(child: PaperEmpty(title: title, hint: subtitle)),
      ),
    );
  }
}

/// Ruled shortcut cell (old dashboard grid). Icon in ink, label under it.
class QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const QuickActionTile(
      {super.key,
      required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return InkWell(
      onTap: onTap,
      child: PaperSheet(
        padding: const EdgeInsets.all(8),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: p.ink, size: 24),
              const SizedBox(height: 6),
              Flexible(
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600, color: p.ink),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ),
            ]),
      ),
    );
  }
}

/// Snackbars: approve ink for success, reject ink for errors, ink for info.
class AppSnackBar {
  static void _show(BuildContext context, String message, Color bg,
      {Duration duration = const Duration(seconds: 3), bool dismiss = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(message, style: const TextStyle(fontSize: 14, color: Colors.white)),
      backgroundColor: bg,
      duration: duration,
      action: dismiss
          ? SnackBarAction(
              label: '✕',
              textColor: Colors.white,
              onPressed: messenger.hideCurrentSnackBar)
          : null,
    ));
  }

  static void success(BuildContext context, String message) =>
      _show(context, message, AppTheme.success);

  static void error(BuildContext context, dynamic exception) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final msg = ApiErrorHelper.extract(exception, isArabic: isAr);
    _show(context, msg, AppTheme.error,
        duration: const Duration(seconds: 5), dismiss: true);
  }

  static void info(BuildContext context, String message) =>
      _show(context, message, AppTheme.textPrimary);
}

/// Extracts a clean, locale-aware message from any exception type.
/// If the error is an [ApiException] with bilingual messages, returns
/// the Arabic or English version based on [isArabic].
class ApiErrorHelper {
  static String extract(dynamic error, {bool isArabic = false}) {
    if (error == null) {
      return isArabic ? 'حدث خطأ غير متوقع' : 'An unexpected error occurred';
    }

    // Bilingual ApiException from match_hr.api.mobile wrapper
    if (error is ApiException) {
      return error.localized(isArabic);
    }

    final raw = error.toString();
    if (raw.isEmpty || raw == 'null') {
      return isArabic ? 'حدث خطأ غير متوقع' : 'An unexpected error occurred';
    }

    // Strip Python exception class prefixes
    final colonMatch = RegExp(r'^[\w.]+(?:Exception|Error)[:\s]+(.+)$', dotAll: true)
        .firstMatch(raw);
    if (colonMatch != null) return colonMatch.group(1)!.trim();

    // Strip traceback lines
    final lines = raw.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    if (lines.length == 1) return lines[0];

    for (final line in lines) {
      if (!line.startsWith('Traceback') &&
          !line.startsWith('File ') &&
          !line.startsWith('frappe.') &&
          !line.contains('  File ')) {
        return line;
      }
    }
    return lines.last;
  }
}

class DateHelper {
  static String formatDate(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      final date = DateTime.parse(dateStr);
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } catch (e) {
      return dateStr;
    }
  }

  static String formatCurrency(dynamic amount) {
    if (amount == null) return '0.00';
    final val = double.tryParse(amount.toString()) ?? 0;
    return val.toStringAsFixed(2).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
  }
}

/// Strips HTML tags from a string and decodes common HTML entities.
String stripHtml(String? input) {
  if (input == null || input.isEmpty) return '';
  // Remove all HTML tags
  var text = input.replaceAll(RegExp(r'<[^>]+>'), ' ');
  // Collapse multiple spaces
  text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  // Decode common HTML entities
  text = text
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&nbsp;', ' ');
  return text;
}
