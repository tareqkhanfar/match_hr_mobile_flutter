import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Section keys — each maps to a visible/hidden preference ─────────────────
class AppSection {
  static const String attendance     = 'section_attendance';
  static const String leaves         = 'section_leaves';
  static const String expenses       = 'section_expenses';
  static const String salary         = 'section_salary';
  static const String tasks          = 'section_tasks';
  static const String shifts         = 'section_shifts';
  static const String advances       = 'section_advances';
  static const String overtime       = 'section_overtime';
  static const String employeeDir    = 'section_employee_dir';
  static const String reports        = 'section_reports';
  static const String notifications  = 'section_notifications';

  // Bottom nav tabs
  static const String tabAttendance  = 'tab_attendance';
  static const String tabLeaves      = 'tab_leaves';
  static const String tabReports     = 'tab_reports';

  // Dashboard widgets
  static const String dashStats      = 'dash_stats';
  static const String dashChart      = 'dash_chart';
  static const String dashQuickActs  = 'dash_quick_actions';
  static const String dashNotifs     = 'dash_recent_notifs';
}

class SettingsProvider with ChangeNotifier {
  SharedPreferences? _prefs;

  // ── Section visibility (all on by default) ────────────────────────────────
  final Map<String, bool> _sections = {
    AppSection.attendance:    true,
    AppSection.leaves:        true,
    AppSection.expenses:      true,
    AppSection.salary:        true,
    AppSection.tasks:         true,
    AppSection.shifts:        true,
    AppSection.advances:      true,
    AppSection.overtime:      true,
    AppSection.employeeDir:   true,
    AppSection.reports:       true,
    AppSection.notifications: true,
    AppSection.dashStats:     true,
    AppSection.dashChart:     true,
    AppSection.dashQuickActs: true,
    AppSection.dashNotifs:    true,
  };

  // ── Other settings ────────────────────────────────────────────────────────
  bool _compactMode      = false;
  bool _showWorkingHours = true;
  bool _showLateEarlyBadges = true;
  bool _confirmCheckin   = false;  // ask "are you sure?" before checkin
  String _defaultTab     = 'home'; // home | attendance | leaves | profile
  String _themeMode      = 'system'; // system | light | dark

  bool get compactMode          => _compactMode;
  bool get showWorkingHours     => _showWorkingHours;
  bool get showLateEarlyBadges  => _showLateEarlyBadges;
  bool get confirmCheckin       => _confirmCheckin;
  String get defaultTab         => _defaultTab;
  String get themeModeKey       => _themeMode;
  ThemeMode get themeMode => switch (_themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  bool isVisible(String section) => _sections[section] ?? true;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _load();
  }

  void _load() {
    for (final key in _sections.keys) {
      _sections[key] = _prefs?.getBool(key) ?? true;
    }
    _compactMode         = _prefs?.getBool('compact_mode')          ?? false;
    _showWorkingHours    = _prefs?.getBool('show_working_hours')     ?? true;
    _showLateEarlyBadges = _prefs?.getBool('show_late_early_badges') ?? true;
    _confirmCheckin      = _prefs?.getBool('confirm_checkin')        ?? false;
    _defaultTab          = _prefs?.getString('default_tab')          ?? 'home';
    _themeMode           = _prefs?.getString('theme_mode')           ?? 'system';
    notifyListeners();
  }

  Future<void> setSection(String key, bool visible) async {
    _sections[key] = visible;
    await _prefs?.setBool(key, visible);
    notifyListeners();
  }

  Future<void> setCompactMode(bool v) async {
    _compactMode = v;
    await _prefs?.setBool('compact_mode', v);
    notifyListeners();
  }

  Future<void> setShowWorkingHours(bool v) async {
    _showWorkingHours = v;
    await _prefs?.setBool('show_working_hours', v);
    notifyListeners();
  }

  Future<void> setShowLateEarlyBadges(bool v) async {
    _showLateEarlyBadges = v;
    await _prefs?.setBool('show_late_early_badges', v);
    notifyListeners();
  }

  Future<void> setConfirmCheckin(bool v) async {
    _confirmCheckin = v;
    await _prefs?.setBool('confirm_checkin', v);
    notifyListeners();
  }

  Future<void> setDefaultTab(String v) async {
    _defaultTab = v;
    await _prefs?.setString('default_tab', v);
    notifyListeners();
  }

  Future<void> setThemeMode(String v) async {
    _themeMode = v;
    await _prefs?.setString('theme_mode', v);
    notifyListeners();
  }

  /// Resets this provider's own preferences only (the language and the
  /// sign-in are kept).
  Future<void> resetAll() async {
    for (final key in [
      ..._sections.keys,
      'compact_mode',
      'show_working_hours',
      'show_late_early_badges',
      'confirm_checkin',
      'default_tab',
      'theme_mode',
    ]) {
      await _prefs?.remove(key);
    }
    _load();
  }
}
