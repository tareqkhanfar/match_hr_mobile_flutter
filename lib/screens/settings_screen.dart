import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../providers/license_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paper.dart';
import 'license_screen.dart';

/// Settings as grouped ruled sheets: appearance, stamping, sections, the
/// opening tab, the licence and a reset.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final settings = context.watch<SettingsProvider>();
    final locale = context.watch<LocaleProvider>();
    final license = context.watch<LicenseProvider>();

    Widget section(String key, String title, {String? sub, bool last = false}) =>
        _SwitchRow(
          title: title,
          subtitle: sub,
          value: settings.isVisible(key),
          onChanged: (v) => settings.setSection(key, v),
          last: last,
        );

    final themes = [
      ('system', l.t('tc.themeSystem')),
      ('light', l.t('tc.themeLight')),
      ('dark', l.t('tc.themeDark')),
    ];
    final tabs = [
      ('home', l.t('tc.tabCard')),
      ('attendance', l.t('tc.tabMonth')),
      ('leaves', l.t('tc.tabRequests')),
      ('profile', l.t('tc.tabAccount')),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l.t('settings'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 6, 16, MediaQuery.paddingOf(context).bottom + 24),
        children: [
          // Appearance
          GroupCaption(l.t('settingsAppearance')),
          SheetList(children: [
            SheetListTile(
              title: l.t('tc.language'),
              value: l.t('tc.languageValue'),
              onTap: locale.toggle,
            ),
          ]),
          const SizedBox(height: 10),
          _Sheet(children: [
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              child: PrintLabel(l.t('tc.theme')),
            ),
            for (var i = 0; i < themes.length; i++)
              TickRow(
                label: themes[i].$2,
                checked: settings.themeModeKey == themes[i].$1,
                last: i == themes.length - 1,
                onTap: () => settings.setThemeMode(themes[i].$1),
              ),
          ]),
          const SizedBox(height: 22),

          // Stamping
          GroupCaption(l.t('settingsAttendance')),
          _Sheet(children: [
            _SwitchRow(
              title: l.t('settingsConfirmCheckin'),
              subtitle: l.t('settingsConfirmCheckinSub'),
              value: settings.confirmCheckin,
              onChanged: settings.setConfirmCheckin,
              last: true,
            ),
          ]),
          const SizedBox(height: 22),

          // Opening tab
          GroupCaption(l.t('settingsDefaultTab')),
          _Sheet(children: [
            for (var i = 0; i < tabs.length; i++)
              TickRow(
                label: tabs[i].$2,
                checked: settings.defaultTab == tabs[i].$1,
                last: i == tabs.length - 1,
                onTap: () => settings.setDefaultTab(tabs[i].$1),
              ),
          ]),
          const SizedBox(height: 22),

          // Sections
          GroupCaption(l.t('settingsSections')),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: MetaText(l.t('tc.sectionsNote')),
          ),
          _Sheet(children: [
            section(AppSection.attendance, l.t('tc.tabMonth')),
            section(AppSection.leaves, l.t('leaves')),
            section(AppSection.expenses, l.t('expenses')),
            section(AppSection.advances, l.t('advances')),
            section(AppSection.overtime, l.t('overtime')),
            section(AppSection.salary, l.t('salary')),
            section(AppSection.tasks, l.t('tasks')),
            section(AppSection.shifts, l.t('shifts')),
            section(AppSection.employeeDir, l.t('employeeDirectory')),
            section(AppSection.reports, l.t('reports')),
            section(AppSection.notifications, l.t('notifications'), last: true),
          ]),
          const SizedBox(height: 22),

          // Licence
          GroupCaption(l.t('licenseInfo')),
          _Sheet(children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(
                            license.customerName.isNotEmpty
                                ? license.customerName
                                : l.t('licenseActive'),
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: p.ink)),
                      ),
                      InkStamp(l.t('tc.sActive'),
                          color: p.approve, tilt: -3, fontSize: 11),
                    ]),
                    if (license.licenseCode.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      StampText(license.licenseCode, size: 14, color: p.stamp),
                    ],
                    if (license.validTo.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      MetaText(l.tf('tc.validUntil', {
                        'd': Fmt.parse(license.validTo) == null
                            ? license.validTo
                            : l.dayMonth(Fmt.parse(license.validTo)!, year: true)
                      })),
                    ],
                    if (license.boundSiteUrl.isNotEmpty)
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: MetaText(license.boundSiteUrl),
                      ),
                  ]),
            ),
          ]),
          const SizedBox(height: 10),
          SheetList(children: [
            SheetListTile(
              title: l.t('licenseDeactivate'),
              titleColor: p.reject,
              onTap: () => _confirmDeactivate(context, l, license),
            ),
          ]),
          const SizedBox(height: 22),

          // Reset
          SheetList(children: [
            SheetListTile(
              title: l.t('settingsResetAll'),
              titleColor: p.reject,
              onTap: () => _confirmReset(context, l, settings),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: MetaText(l.t('settingsResetAllSub')),
          ),
          const SizedBox(height: 22),
          SheetList(children: [
            SheetListTile(
              title: l.t('tc.privacyPolicy'),
              onTap: () => launchUrl(
                  Uri.parse('https://matchprosys.com/privacy-match-hr.html'),
                  mode: LaunchMode.externalApplication),
            ),
          ]),
          const SizedBox(height: 32),
          Center(
            child: Column(children: [
              Text('Match HR 1.0.0',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: p.muted)),
              const SizedBox(height: 2),
              MetaText(l.t('poweredBy')),
            ]),
          ),
        ],
      ),
    );
  }

  void _confirmDeactivate(
      BuildContext context, AppLocalizations l, LicenseProvider license) {
    final p = Paper.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('licenseDeactivate')),
        content: Text(l.t('licenseDeactivateConfirm')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(l.t('cancel'))),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: p.reject),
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
            child: Text(l.t('licenseDeactivate')),
          ),
        ],
      ),
    );
  }

  void _confirmReset(
      BuildContext context, AppLocalizations l, SettingsProvider settings) {
    final p = Paper.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('settingsResetAll')),
        content: Text(l.t('settingsResetConfirm')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(l.t('cancel'))),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: p.reject),
            onPressed: () async {
              Navigator.pop(ctx);
              await settings.resetAll();
              if (context.mounted) {
                AppSnackBar.success(context, l.t('settingsResetDone'));
              }
            },
            child: Text(l.t('settingsResetAll')),
          ),
        ],
      ),
    );
  }
}

/// A white sheet holding ruled rows, padded at the sides.
class _Sheet extends StatelessWidget {
  final List<Widget> children;
  const _Sheet({required this.children});
  @override
  Widget build(BuildContext context) => PaperSheet(
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: children));
}

class _SwitchRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool last;
  const _SwitchRow({
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return MergeSemantics(
      child: RuledRow(
        last: last,
        padding: const EdgeInsets.symmetric(vertical: 6),
        onTap: () => onChanged(!value),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 16, color: value ? p.ink : p.muted)),
              if (subtitle != null) MetaText(subtitle!),
            ]),
          ),
          const SizedBox(width: 10),
          Switch.adaptive(value: value, onChanged: onChanged),
        ]),
      ),
    );
  }
}
