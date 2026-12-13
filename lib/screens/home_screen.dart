import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/settings_provider.dart';
import '../utils/theme.dart';
import '../widgets/paper.dart';
import 'account_screen.dart';
import 'card_screen.dart';
import 'month_screen.dart';
import 'payslip_screen.dart';
import 'requests_screen.dart';

/// App shell: five index tabs (iOS) / navigation bar (Android).
/// البطاقة · الشهر · طلباتي · الراتب · حسابي
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _cardKey = GlobalKey<CardScreenState>();
  final _monthKey = GlobalKey<MonthScreenState>();
  final _requestsKey = GlobalKey<RequestsScreenState>();
  final _salaryKey = GlobalKey<PayslipScreenState>();
  final _accountKey = GlobalKey<AccountScreenState>();

  String _active = 'card';
  final Set<String> _visited = {'card'};
  bool _defaultApplied = false;

  List<String> _keys(SettingsProvider s) => [
        'card',
        if (s.isVisible(AppSection.attendance)) 'month',
        if (s.isVisible(AppSection.leaves) ||
            s.isVisible(AppSection.expenses) ||
            s.isVisible(AppSection.advances) ||
            s.isVisible(AppSection.overtime))
          'requests',
        if (s.isVisible(AppSection.salary)) 'salary',
        'account',
      ];

  void _applyDefault(SettingsProvider s, List<String> keys) {
    if (_defaultApplied) return;
    _defaultApplied = true;
    final want = switch (s.defaultTab) {
      'attendance' => 'month',
      'leaves' => 'requests',
      'profile' => 'account',
      _ => 'card',
    };
    if (keys.contains(want)) {
      _active = want;
      _visited.add(want);
    }
  }

  void _select(String key) {
    if (key == _active) {
      _reload(key);
      return;
    }
    HapticFeedback.selectionClick();
    final revisit = _visited.contains(key);
    setState(() {
      _active = key;
      _visited.add(key);
    });
    if (revisit) _reload(key);
  }

  void _reload(String key) {
    switch (key) {
      case 'card':
        _cardKey.currentState?.reload();
      case 'month':
        _monthKey.currentState?.reload();
      case 'requests':
        _requestsKey.currentState?.reload();
      case 'salary':
        _salaryKey.currentState?.reload();
      case 'account':
        _accountKey.currentState?.reload();
    }
  }

  Widget _screen(String key) => switch (key) {
        'month' => MonthScreen(key: _monthKey),
        'requests' => RequestsScreen(key: _requestsKey),
        'salary' => PayslipScreen(key: _salaryKey),
        'account' => AccountScreen(key: _accountKey),
        _ => CardScreen(
            key: _cardKey,
            onOpenRequests: () => _select(
                _keys(context.read<SettingsProvider>()).contains('requests')
                    ? 'requests'
                    : 'card')),
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = context.watch<SettingsProvider>();
    final keys = _keys(s);
    _applyDefault(s, keys);
    if (!keys.contains(_active)) _active = 'card';
    final index = keys.indexOf(_active);
    final p = Paper.of(context);

    const icons = {
      'card': LineIcons.card,
      'month': LineIcons.month,
      'requests': LineIcons.requests,
      'salary': LineIcons.salary,
      'account': LineIcons.account,
    };
    final labels = {
      'card': l.t('tc.tabCard'),
      'month': l.t('tc.tabMonth'),
      'requests': l.t('tc.tabRequests'),
      'salary': l.t('tc.tabSalary'),
      'account': l.t('tc.tabAccount'),
    };

    return PopScope(
      canPop: _active == 'card',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select('card');
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: p.desk,
          body: IndexedStack(
            index: index,
            children: [
              for (final k in keys)
                _visited.contains(k) ? _screen(k) : const SizedBox.shrink(),
            ],
          ),
          bottomNavigationBar: PaperTabBar(
            tabs: [for (final k in keys) PaperTab(k, labels[k]!, icons[k]!)],
            index: index,
            onTap: (i) => _select(keys[i]),
          ),
        ),
      ),
    );
  }
}
