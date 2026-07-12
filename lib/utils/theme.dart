import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Match Systems Brand Colors
  static const Color primary = Color(0xFF03A9F4);      // Match Systems Blue
  static const Color primaryLight = Color(0xFF29B6F6); // Light Blue
  static const Color primaryDark = Color(0xFF0277BD);  // Dark Blue
  static const Color accent = Color(0xFF8BC34A);       // Match Systems Green
  static const Color accentDark = Color(0xFF689F38);   // Dark Green
  static const Color accentOrange = Color(0xFFFF7043); // Orange (alerts)
  static const Color otPrimary = Color(0xFF6D28D9);    // Overtime Purple

  // Surface & Background
  static const Color surface = Color(0xFFF5F8FA);
  static const Color cardColor = Colors.white;

  // Text
  static const Color textPrimary = Color(0xFF1A2138);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textLight = Color(0xFF9CA3AF);

  // Borders
  static const Color dividerColor = Color(0xFFE5E7EB);

  // Status Colors
  static const Color success = Color(0xFF8BC34A);  // Brand Green
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF03A9F4);     // Brand Blue

  static Color getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'draft':
        return const Color(0xFF6B7280);
      case 'pending':
      case 'open':
      case 'pending approval':
        return warning;
      case 'approved':
      case 'completed':
      case 'present':
        return success;
      case 'rejected':
      case 'absent':
        return error;
      case 'submitted':
      case 'working':
        return primary;
      case 'cancelled':
        return const Color(0xFF9CA3AF);
      default:
        return const Color(0xFF6B7280);
    }
  }

  static ThemeData get lightTheme {
    final cairoTextTheme = GoogleFonts.cairoTextTheme();
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primary,
      scaffoldBackgroundColor: surface,
      textTheme: cairoTextTheme,
      primaryTextTheme: cairoTextTheme,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: accent,
        surface: surface,
        error: error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: dividerColor, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          textStyle:
              const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: dividerColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      chipTheme: ChipThemeData(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: const BorderSide(color: dividerColor),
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
