/// Small formatting helpers for stamped values. Digits stay Latin (0-9) in
/// both languages, as printed time cards do.
class Fmt {
  Fmt._();

  /// "2026-12-12 07:56:10" or ISO → "07:56". Empty when null.
  static String hm(Object? dateTime) {
    final d = parse(dateTime);
    if (d == null) return '';
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  static String hmOf(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  /// Drops ERPNext's " - ABBR" company suffix from link names.
  static String clean(Object? v) =>
      (v?.toString() ?? '').replaceAll(RegExp(r' - [A-Za-z0-9]+$'), '').trim();

  static DateTime? parse(Object? v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    final s = v.toString().trim();
    if (s.isEmpty || s == 'null') return null;
    return DateTime.tryParse(s.replaceFirst(' ', 'T'));
  }

  /// 8.18 → "8:11". 0 → "".
  static String hours(Object? h, {bool zeroEmpty = true}) {
    final v = num.tryParse('${h ?? 0}')?.toDouble() ?? 0;
    if (v <= 0 && zeroEmpty) return '';
    final mins = (v * 60).round();
    return '${mins ~/ 60}:${(mins % 60).toString().padLeft(2, '0')}';
  }

  /// 6.5 → "6.5", 8.0 → "8".
  static String num1(Object? h) {
    final v = num.tryParse('${h ?? 0}')?.toDouble() ?? 0;
    return v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
  }

  /// 4850 → "4,850.00".
  static String money(Object? amount) {
    final v = num.tryParse('${amount ?? 0}')?.toDouble() ?? 0;
    final neg = v < 0;
    final s = v.abs().toStringAsFixed(2).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
    return neg ? '-$s' : s;
  }

  static String moneyCur(Object? amount, String currency) =>
      '${money(amount)} ${symbol(currency)}';

  static String symbol(String currency) {
    switch (currency.toUpperCase()) {
      case 'ILS':
        return '₪';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'JOD':
        return 'JD';
      default:
        return currency;
    }
  }

  /// DateTime → "2026-12-12".
  static String ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// DateTime → "2026-12".
  static String ym(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
