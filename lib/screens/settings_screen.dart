import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/license_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import 'license_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = context.watch<SettingsProvider>();
    final locale = context.watch<LocaleProvider>();

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: Text(l.t('settings')),
        backgroundColor: AppTheme.primary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          // ── App Appearance ─────────────────────────────────────────────────
          _SectionHeader(title: l.t('settingsAppearance'), icon: Icons.palette_rounded),
          _SettingsCard(children: [
            _SwitchTile(
              icon: Icons.language_rounded,
              iconColor: AppTheme.primary,
              title: l.t('language'),
              subtitle: locale.isArabic ? 'العربية' : 'English',
              value: locale.isArabic,
              onChanged: (_) => locale.toggle(),
            ),
            _Divider(),
            _SwitchTile(
              icon: Icons.view_compact_rounded,
              iconColor: AppTheme.primaryDark,
              title: l.t('settingsCompact'),
              subtitle: l.t('settingsCompactSub'),
              value: settings.compactMode,
              onChanged: (v) => settings.setCompactMode(v),
            ),
          ]),
          const SizedBox(height: 20),

          // ── Sections — controls shortcuts + nav tabs + whole screen ──────────
          _SectionHeader(title: l.t('settingsSections'), icon: Icons.grid_view_rounded),
          _SettingsCard(children: [
            _SectionNote(l.t('settingsSectionsNote')),
            _Divider(),
            _VisibilityTile(
              icon: Icons.fingerprint_rounded,
              iconColor: AppTheme.success,
              title: l.t('attendance'),
              subtitle: l.t('settingsSectionBoth'),
              sectionKey: AppSection.attendance,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.beach_access_rounded,
              iconColor: AppTheme.primary,
              title: l.t('leaves'),
              subtitle: l.t('settingsSectionBoth'),
              sectionKey: AppSection.leaves,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.bar_chart_rounded,
              iconColor: AppTheme.primaryDark,
              title: l.t('reports'),
              subtitle: l.t('settingsSectionBoth'),
              sectionKey: AppSection.reports,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.receipt_long_rounded,
              iconColor: AppTheme.accentOrange,
              title: l.t('expenses'),
              sectionKey: AppSection.expenses,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.account_balance_wallet_rounded,
              iconColor: AppTheme.accent,
              title: l.t('salary'),
              sectionKey: AppSection.salary,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.task_alt_rounded,
              iconColor: AppTheme.primaryDark,
              title: l.t('tasks'),
              sectionKey: AppSection.tasks,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.schedule_rounded,
              iconColor: AppTheme.info,
              title: l.t('shifts'),
              sectionKey: AppSection.shifts,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.savings_rounded,
              iconColor: AppTheme.accentDark,
              title: l.t('advances'),
              sectionKey: AppSection.advances,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.more_time_rounded,
              iconColor: AppTheme.otPrimary,
              title: l.t('overtime'),
              sectionKey: AppSection.overtime,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.people_rounded,
              iconColor: const Color(0xFF7C4DFF),
              title: l.t('employeeDirectory'),
              sectionKey: AppSection.employeeDir,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.notifications_rounded,
              iconColor: AppTheme.warning,
              title: l.t('notifications'),
              sectionKey: AppSection.notifications,
              settings: settings,
            ),
          ]),
          const SizedBox(height: 20),

          // ── Dashboard Widgets ──────────────────────────────────────────────
          _SectionHeader(title: l.t('settingsDashboard'), icon: Icons.dashboard_rounded),
          _SettingsCard(children: [
            _VisibilityTile(
              icon: Icons.analytics_rounded,
              iconColor: AppTheme.primary,
              title: l.t('settingsDashStats'),
              sectionKey: AppSection.dashStats,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.pie_chart_rounded,
              iconColor: AppTheme.accent,
              title: l.t('settingsDashChart'),
              sectionKey: AppSection.dashChart,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.grid_view_rounded,
              iconColor: AppTheme.accentOrange,
              title: l.t('quickActions'),
              sectionKey: AppSection.dashQuickActs,
              settings: settings,
            ),
            _Divider(),
            _VisibilityTile(
              icon: Icons.notifications_rounded,
              iconColor: AppTheme.warning,
              title: l.t('notifications'),
              sectionKey: AppSection.dashNotifs,
              settings: settings,
            ),
          ]),
          const SizedBox(height: 20),

          // ── Attendance Settings ────────────────────────────────────────────
          _SectionHeader(title: l.t('settingsAttendance'), icon: Icons.fingerprint_rounded),
          _SettingsCard(children: [
            _SwitchTile(
              icon: Icons.timer_rounded,
              iconColor: AppTheme.primary,
              title: l.t('settingsShowHours'),
              subtitle: l.t('settingsShowHoursSub'),
              value: settings.showWorkingHours,
              onChanged: (v) => settings.setShowWorkingHours(v),
            ),
            _Divider(),
            _SwitchTile(
              icon: Icons.schedule_rounded,
              iconColor: AppTheme.warning,
              title: l.t('settingsShowBadges'),
              subtitle: l.t('settingsShowBadgesSub'),
              value: settings.showLateEarlyBadges,
              onChanged: (v) => settings.setShowLateEarlyBadges(v),
            ),
            _Divider(),
            _SwitchTile(
              icon: Icons.check_circle_outline_rounded,
              iconColor: AppTheme.success,
              title: l.t('settingsConfirmCheckin'),
              subtitle: l.t('settingsConfirmCheckinSub'),
              value: settings.confirmCheckin,
              onChanged: (v) => settings.setConfirmCheckin(v),
            ),
          ]),
          const SizedBox(height: 20),

          // ── Default Landing Tab ────────────────────────────────────────────
          _SectionHeader(title: l.t('settingsDefaultTab'), icon: Icons.home_rounded),
          _SettingsCard(children: [
            _RadioTile(
              title: l.t('home'),
              value: 'home',
              groupValue: settings.defaultTab,
              onChanged: (v) => settings.setDefaultTab(v!),
              icon: Icons.dashboard_rounded,
              iconColor: AppTheme.primary,
            ),
            _Divider(),
            _RadioTile(
              title: l.t('attendance'),
              value: 'attendance',
              groupValue: settings.defaultTab,
              onChanged: (v) => settings.setDefaultTab(v!),
              icon: Icons.fingerprint_rounded,
              iconColor: AppTheme.success,
            ),
            _Divider(),
            _RadioTile(
              title: l.t('leaves'),
              value: 'leaves',
              groupValue: settings.defaultTab,
              onChanged: (v) => settings.setDefaultTab(v!),
              icon: Icons.event_note_rounded,
              iconColor: AppTheme.info,
            ),
            _Divider(),
            _RadioTile(
              title: l.t('profile'),
              value: 'profile',
              groupValue: settings.defaultTab,
              onChanged: (v) => settings.setDefaultTab(v!),
              icon: Icons.person_rounded,
              iconColor: AppTheme.accentDark,
            ),
          ]),
          const SizedBox(height: 20),

          // ── Reset ──────────────────────────────────────────────────────────
          _SectionHeader(title: l.t('settingsReset'), icon: Icons.restore_rounded),
          _SettingsCard(children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: AppTheme.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.restore_rounded, color: AppTheme.error, size: 20),
              ),
              title: Text(l.t('settingsResetAll'),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.error)),
              subtitle: Text(l.t('settingsResetAllSub'),
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              trailing: const Icon(Icons.chevron_right_rounded,
                  color: AppTheme.textLight, size: 20),
              onTap: () => _confirmReset(context, l, settings),
            ),
          ]),

          const SizedBox(height: 20),

          // ── License Info ──────────────────────────────────────────────────
          _SectionHeader(title: l.t('licenseInfo'), icon: Icons.verified_rounded),
          _buildLicenseCard(context, l),

          const SizedBox(height: 40),

          // ── App Info ───────────────────────────────────────────────────────
          Center(
            child: Column(children: [
              const Text('Match HR',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textSecondary)),
              const SizedBox(height: 2),
              Text(l.t('poweredByErpNext'),
                  style: const TextStyle(fontSize: 11, color: AppTheme.textLight)),
              const SizedBox(height: 4),
              const Text('v1.0.0',
                  style: TextStyle(fontSize: 11, color: AppTheme.textLight)),
            ]),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildLicenseCard(BuildContext context, AppLocalizations l) {
    final license = context.watch<LicenseProvider>();
    final code = license.licenseCode;
    final customer = license.customerName;
    final validTo = license.validTo;
    final siteUrl = license.boundSiteUrl;

    return _SettingsCard(children: [
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: AppTheme.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.check_circle_rounded,
              color: AppTheme.success, size: 20),
        ),
        title: Text(
          customer.isNotEmpty ? customer : l.t('licenseActive'),
          style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (code.isNotEmpty)
              Text(code,
                  style: const TextStyle(
                      fontSize: 11, fontFamily: 'monospace',
                      color: AppTheme.textSecondary)),
            if (validTo.isNotEmpty)
              Text('${l.t('licenseValidTo')}: $validTo',
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textSecondary)),
            if (siteUrl.isNotEmpty)
              Text(siteUrl,
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textLight)),
          ],
        ),
      ),
      _Divider(),
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.link_off_rounded,
              color: AppTheme.error, size: 20),
        ),
        title: Text(l.t('licenseDeactivate'),
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600,
                color: AppTheme.error)),
        subtitle: Text(l.t('licenseDeactivateSub'),
            style: const TextStyle(
                fontSize: 12, color: AppTheme.textSecondary)),
        trailing: const Icon(Icons.chevron_right_rounded,
            color: AppTheme.textLight, size: 20),
        onTap: () => _confirmDeactivate(context, l, license),
      ),
    ]);
  }

  void _confirmDeactivate(
      BuildContext context, AppLocalizations l, LicenseProvider license) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l.t('licenseDeactivate'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(l.t('licenseDeactivateConfirm'),
            style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.t('cancel'),
                style: const TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await license.deactivate();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                      builder: (_) => const LicenseActivationScreen()),
                  (_) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: Text(l.t('licenseDeactivate')),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context, AppLocalizations l, SettingsProvider settings) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l.t('settingsResetAll'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(l.t('settingsResetConfirm'),
            style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.t('cancel'),
                style: const TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await settings.resetAll();
              if (context.mounted) {
                AppSnackBar.success(context, l.t('settingsResetDone'));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: Text(l.t('settingsResetAll')),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Reusable widgets
// =============================================================================

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 4),
      child: Row(children: [
        Icon(icon, size: 15, color: AppTheme.primary),
        const SizedBox(width: 7),
        Text(title,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary,
                letterSpacing: 0.5)),
      ]),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.dividerColor),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.dividerColor);
  }
}

class _SectionNote extends StatelessWidget {
  final String text;
  const _SectionNote(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Text(text,
          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      trailing: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primary,
      ),
    );
  }
}

class _VisibilityTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final String sectionKey;
  final SettingsProvider settings;
  const _VisibilityTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    required this.sectionKey,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    final visible = settings.isVisible(sectionKey);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: visible
                ? iconColor.withValues(alpha: 0.1)
                : AppTheme.dividerColor,
            borderRadius: BorderRadius.circular(10)),
        child: Icon(icon,
            color: visible ? iconColor : AppTheme.textLight, size: 20),
      ),
      title: Text(title,
          style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: visible ? AppTheme.textPrimary : AppTheme.textLight)),
      subtitle: subtitle != null
          ? Text(subtitle!,
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary))
          : null,
      trailing: Switch.adaptive(
        value: visible,
        onChanged: (v) => settings.setSection(sectionKey, v),
        activeColor: iconColor,
      ),
    );
  }
}

class _RadioTile extends StatelessWidget {
  final String title;
  final String value;
  final String groupValue;
  final ValueChanged<String?> onChanged;
  final IconData icon;
  final Color iconColor;
  const _RadioTile({
    required this.title,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: selected
                ? iconColor.withValues(alpha: 0.12)
                : AppTheme.dividerColor,
            borderRadius: BorderRadius.circular(10)),
        child: Icon(icon,
            color: selected ? iconColor : AppTheme.textLight, size: 20),
      ),
      title: Text(title,
          style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppTheme.textPrimary : AppTheme.textSecondary)),
      trailing: Radio<String>(
        value: value,
        groupValue: groupValue,
        onChanged: onChanged,
        activeColor: iconColor,
      ),
      onTap: () => onChanged(value),
    );
  }
}
