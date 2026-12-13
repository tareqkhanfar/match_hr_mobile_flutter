import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// "بطاقة الدوام" — the time-card design system. See DESIGN.md.
///
/// Every colour a widget needs lives in [PaperColors], read with
/// `Paper.of(context)` so light and dark both work. The static constants on
/// [AppTheme] are the light values, kept so screens that have not been
/// rebuilt yet keep compiling and pick up the new palette.
@immutable
class PaperColors extends ThemeExtension<PaperColors> {
  final Color desk; // scaffold behind the sheets
  final Color sheet; // the printed card
  final Color edge; // 1px sheet border
  final Color ink; // body text
  final Color muted; // secondary text
  final Color faint; // tertiary text, placeholders
  final Color print; // printed headings, rules, actions
  final Color rule; // light ruled lines inside a sheet
  final Color stamp; // stamped times and amounts
  final Color approve;
  final Color reject;
  final Color pending; // signature line, late
  final Color highlight; // today's row
  final Color field; // text field fill
  final Color dots; // dotted leader / signature line
  final Color offDay; // weekend / holiday cell

  const PaperColors({
    required this.desk,
    required this.sheet,
    required this.edge,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.print,
    required this.rule,
    required this.stamp,
    required this.approve,
    required this.reject,
    required this.pending,
    required this.highlight,
    required this.field,
    required this.dots,
    required this.offDay,
  });

  static const light = PaperColors(
    desk: Color(0xFFE6EBEF),
    sheet: Color(0xFFFFFFFF),
    edge: Color(0xFFC9D3DC),
    ink: Color(0xFF0F2438),
    muted: Color(0xFF4F6072),
    faint: Color(0xFF7A8B9C),
    print: Color(0xFF0277BD),
    rule: Color(0x380277BD), // rgba(2,119,189,.22)
    stamp: Color(0xFF173F8A),
    approve: Color(0xFF3F7A12),
    reject: Color(0xFFB3261E),
    pending: Color(0xFF8A5600),
    highlight: Color(0xFFFFF3BF),
    field: Color(0xFFF3F6F8),
    dots: Color(0xFF8494A4),
    offDay: Color(0xFFEEF2F5),
  );

  static const dark = PaperColors(
    desk: Color(0xFF0E1A26),
    sheet: Color(0xFF15263A),
    edge: Color(0xFF2A3F57),
    ink: Color(0xFFE6EDF3),
    muted: Color(0xFF9AABBD),
    faint: Color(0xFF7D8FA3),
    print: Color(0xFF4FABE6),
    rule: Color(0x474FABE6),
    stamp: Color(0xFF9DB8F2),
    approve: Color(0xFF9BCB6B),
    reject: Color(0xFFF08A80),
    pending: Color(0xFFE8B04B),
    highlight: Color(0xFF3A3418),
    field: Color(0xFF1B2F45),
    dots: Color(0xFF5E738A),
    offDay: Color(0xFF122133),
  );

  @override
  PaperColors copyWith() => this;

  @override
  PaperColors lerp(ThemeExtension<PaperColors>? other, double t) {
    if (other is! PaperColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return PaperColors(
      desk: l(desk, other.desk),
      sheet: l(sheet, other.sheet),
      edge: l(edge, other.edge),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      faint: l(faint, other.faint),
      print: l(print, other.print),
      rule: l(rule, other.rule),
      stamp: l(stamp, other.stamp),
      approve: l(approve, other.approve),
      reject: l(reject, other.reject),
      pending: l(pending, other.pending),
      highlight: l(highlight, other.highlight),
      field: l(field, other.field),
      dots: l(dots, other.dots),
      offDay: l(offDay, other.offDay),
    );
  }
}

/// Short accessor: `final p = Paper.of(context);`
class Paper {
  static PaperColors of(BuildContext context) =>
      Theme.of(context).extension<PaperColors>() ?? PaperColors.light;

  /// Courier Prime 700: only for values that were "stamped" onto the card
  /// (times, amounts, counts, document numbers). Never for labels or buttons.
  static TextStyle stamp({double size = 16, Color? color}) {
    final s = GoogleFonts.courierPrime(
        fontSize: size, fontWeight: FontWeight.w700, color: color, height: 1.2);
    // Courier Prime has no Arabic or ₪: fall back to the UI face for those.
    return s.copyWith(fontFamilyFallback: [
      ...?s.fontFamilyFallback,
      GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.w700).fontFamily!,
      'IBMPlexSansArabic',
    ]);
  }

  /// Printed form label: 13/700 in print blue.
  static TextStyle label(BuildContext context, {double size = 13}) => TextStyle(
      fontSize: size, fontWeight: FontWeight.w700, color: of(context).print);

  static const double sheetRadius = 3;
  static const double buttonRadius = 4;
}

class AppTheme {
  // ── Light tokens (legacy names kept as aliases) ──────────────────────────
  static const Color primary = Color(0xFF0277BD); // print blue / actions
  static const Color primaryLight = Color(0xFF0277BD);
  static const Color primaryDark = Color(0xFF0F2438); // ink
  static const Color accent = Color(0xFF3F7A12); // approve ink
  static const Color accentDark = Color(0xFF3F7A12);
  static const Color accentOrange = Color(0xFF8A5600); // pending ink
  static const Color otPrimary = Color(0xFF173F8A); // stamp ink

  // Brand marks: decorative only (logo, splash), never for text.
  static const Color brandSky = Color(0xFF03A9F4);
  static const Color brandGreen = Color(0xFF8BC34A);

  static const Color surface = Color(0xFFE6EBEF);
  static const Color cardColor = Color(0xFFFFFFFF);

  static const Color textPrimary = Color(0xFF0F2438);
  static const Color textSecondary = Color(0xFF4F6072);
  static const Color textLight = Color(0xFF7A8B9C);

  static const Color dividerColor = Color(0xFFC9D3DC);

  static const Color success = Color(0xFF3F7A12);
  static const Color warning = Color(0xFF8A5600);
  static const Color error = Color(0xFFB3261E);
  static const Color info = Color(0xFF0277BD);

  static Color getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
      case 'open':
      case 'pending approval':
      case 'draft':
      case 'unpaid':
        return warning;
      case 'approved':
      case 'completed':
      case 'present':
      case 'paid':
      case 'claimed':
        return success;
      case 'rejected':
      case 'absent':
      case 'overdue':
        return error;
      case 'submitted':
      case 'working':
        return primary;
      case 'cancelled':
        return textLight;
      default:
        return textSecondary;
    }
  }

  static ThemeData get lightTheme => _build(Brightness.light, PaperColors.light);
  static ThemeData get darkTheme => _build(Brightness.dark, PaperColors.dark);

  static ThemeData _build(Brightness b, PaperColors p) {
    final base = b == Brightness.light
        ? ThemeData.light(useMaterial3: true)
        : ThemeData.dark(useMaterial3: true);
    final text = GoogleFonts.ibmPlexSansArabicTextTheme(base.textTheme)
        .apply(bodyColor: p.ink, displayColor: p.ink)
        .copyWith(
          headlineMedium: GoogleFonts.ibmPlexSansArabic(
              fontSize: 28, fontWeight: FontWeight.w700, color: p.ink, height: 1.3),
          titleLarge: GoogleFonts.ibmPlexSansArabic(
              fontSize: 20, fontWeight: FontWeight.w700, color: p.ink),
          titleMedium: GoogleFonts.ibmPlexSansArabic(
              fontSize: 17, fontWeight: FontWeight.w600, color: p.ink),
          bodyLarge: GoogleFonts.ibmPlexSansArabic(fontSize: 16, color: p.ink),
          bodyMedium: GoogleFonts.ibmPlexSansArabic(fontSize: 15, color: p.ink),
          bodySmall: GoogleFonts.ibmPlexSansArabic(fontSize: 13, color: p.muted),
          labelLarge: GoogleFonts.ibmPlexSansArabic(
              fontSize: 16, fontWeight: FontWeight.w700),
        );
    final buttonShape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Paper.buttonRadius));
    final onPrint = b == Brightness.light ? Colors.white : const Color(0xFF0E1A26);
    final fieldBorder = UnderlineInputBorder(
        borderSide: BorderSide(color: p.ink, width: 2),
        borderRadius: BorderRadius.zero);

    return base.copyWith(
      brightness: b,
      primaryColor: p.print,
      scaffoldBackgroundColor: p.desk,
      canvasColor: p.desk,
      dividerColor: p.edge,
      textTheme: text,
      primaryTextTheme: text,
      extensions: [p],
      colorScheme: ColorScheme(
        brightness: b,
        primary: p.print,
        onPrimary: onPrint,
        secondary: p.stamp,
        onSecondary: onPrint,
        tertiary: p.approve,
        error: p.reject,
        onError: onPrint,
        surface: p.sheet,
        onSurface: p.ink,
        onSurfaceVariant: p.muted,
        outline: p.edge,
        outlineVariant: p.rule,
        surfaceContainerHighest: p.field,
        surfaceContainerHigh: p.sheet,
        surfaceContainer: p.sheet,
        surfaceContainerLow: p.sheet,
        secondaryContainer: p.highlight,
        onSecondaryContainer: p.ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.desk,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.ibmPlexSansArabic(
            fontSize: 17, fontWeight: FontWeight.w700, color: p.ink),
        iconTheme: IconThemeData(color: p.ink),
        actionsIconTheme: IconThemeData(color: p.ink),
      ),
      cardTheme: CardThemeData(
        color: p.sheet,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Paper.sheetRadius),
          side: BorderSide(color: p.edge, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.rule, thickness: 1, space: 1),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.print,
          foregroundColor: onPrint,
          elevation: 0,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: buttonShape,
          textStyle: GoogleFonts.ibmPlexSansArabic(
              fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.print,
          foregroundColor: onPrint,
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          textStyle: GoogleFonts.ibmPlexSansArabic(
              fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.print,
          minimumSize: const Size(64, 48),
          side: BorderSide(color: p.print, width: 1.5),
          shape: buttonShape,
          textStyle: GoogleFonts.ibmPlexSansArabic(
              fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.print,
          minimumSize: const Size(44, 44),
          textStyle: GoogleFonts.ibmPlexSansArabic(
              fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
            foregroundColor: p.ink, minimumSize: const Size(44, 44)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.field,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        labelStyle: TextStyle(color: p.muted),
        floatingLabelStyle:
            TextStyle(color: p.print, fontWeight: FontWeight.w700),
        hintStyle: TextStyle(color: p.faint),
        prefixIconColor: p.muted,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: p.print, width: 2.5),
            borderRadius: BorderRadius.zero),
        errorBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: p.reject, width: 2),
            borderRadius: BorderRadius.zero),
        focusedErrorBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: p.reject, width: 2.5),
            borderRadius: BorderRadius.zero),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.print,
        foregroundColor: onPrint,
        elevation: 0,
        shape: buttonShape,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.sheet,
        selectedColor: p.highlight,
        labelStyle: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
        side: BorderSide(color: p.edge),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.desk,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.ink,
        indicatorShape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        height: 72,
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? p.desk : p.muted,
            size: 24)),
        labelTextStyle: WidgetStateProperty.resolveWith((s) =>
            GoogleFonts.ibmPlexSansArabic(
                fontSize: 12,
                fontWeight: s.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w600,
                color: s.contains(WidgetState.selected) ? p.ink : p.muted)),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: p.ink,
        unselectedLabelColor: p.muted,
        indicatorColor: p.ink,
        dividerColor: p.edge,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: GoogleFonts.ibmPlexSansArabic(
            fontSize: 15, fontWeight: FontWeight.w700),
        unselectedLabelStyle: GoogleFonts.ibmPlexSansArabic(
            fontSize: 15, fontWeight: FontWeight.w600),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.sheet,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.sheet,
        showDragHandle: true,
        dragHandleColor: p.edge,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.sheet,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: p.edge)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.ink,
        contentTextStyle:
            GoogleFonts.ibmPlexSansArabic(fontSize: 14, color: p.sheet),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? p.approve : null),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? p.ink : Colors.transparent),
        checkColor: WidgetStatePropertyAll(p.sheet),
        side: BorderSide(color: p.ink, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? p.stamp : p.ink),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.print),
      listTileTheme: ListTileThemeData(
        iconColor: p.muted,
        textColor: p.ink,
        minVerticalPadding: 10,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.sheet,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: BorderSide(color: p.edge)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.sheet,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: p.ink,
        headerForegroundColor: p.sheet,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}

class AppConstants {
  static const String appName = 'Match Systems';
  static const String appTagline = 'Employee Portal';
  static const List<String> leaveTypes = [
    'Casual Leave', 'Sick Leave', 'Earned Leave',
    'Leave Without Pay', 'Compensatory Off', 'Privilege Leave'
  ];
  static const List<String> expenseTypes = [
    'Travel', 'Food and Beverage', 'Calls', 'Medical',
    'Miscellaneous', 'Office Supplies', 'Transportation'
  ];
  static const List<String> taskStatuses = [
    'Open', 'Working', 'Pending Review', 'Overdue', 'Completed', 'Cancelled'
  ];
}
