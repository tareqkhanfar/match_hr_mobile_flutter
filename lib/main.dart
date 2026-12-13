import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'l10n/app_localizations.dart';
import 'providers/auth_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/license_provider.dart';
import 'services/erpnext_api_service.dart';
import 'utils/theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/license_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  runApp(const MatchSystemsApp());
}

class MatchSystemsApp extends StatelessWidget {
  const MatchSystemsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LicenseProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..init()),
      ],
      child: Consumer2<LocaleProvider, SettingsProvider>(
        builder: (_, localeProvider, settings, __) => MaterialApp(
          title: 'Match HR',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: settings.themeMode,
          debugShowCheckedModeBanner: false,
          // Status bar icons follow the theme on screens without an app bar.
          builder: (ctx, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: Theme.of(ctx).brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                    .copyWith(statusBarColor: Colors.transparent)
                : SystemUiOverlayStyle.dark
                    .copyWith(statusBarColor: Colors.transparent),
            child: child!,
          ),
          locale: localeProvider.locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const SplashScreen(),
        ),
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
      duration: const Duration(milliseconds: 420), vsync: this);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.of(context).disableAnimations) {
        _ctrl.value = 1;
      } else {
        _ctrl.forward();
      }
    });
    _check();
  }

  Future<void> _check() async {
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    // ── Step 1: License check ───────────────────────────────────────────────
    final license = context.read<LicenseProvider>();
    await license.init();
    if (!mounted) return;

    if (license.status == LicenseStatus.notActivated) {
      _navigateTo(const LicenseActivationScreen());
      return;
    }

    if (license.status == LicenseStatus.expired) {
      _navigateTo(const LicenseExpiredScreen());
      return;
    }

    // ── Step 2: Set ERP site URL from license ───────────────────────────────
    final erpUrl = license.erpSiteUrl;
    if (erpUrl.isNotEmpty) {
      ErpNextApiService().setBaseUrl(erpUrl);
    }

    // ── Step 3: Auth check ──────────────────────────────────────────────────
    final auth = context.read<AuthProvider>();
    await auth.checkAuth();
    if (!mounted) return;
    _navigateTo(auth.isAuthenticated ? const HomeScreen() : const LoginScreen());
  }

  void _navigateTo(Widget screen) {
    Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => screen,
        transitionsBuilder: (_, a, __, c) =>
            FadeTransition(opacity: a, child: c),
        transitionDuration: const Duration(milliseconds: 250)));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Scaffold(
      body: Center(
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 96,
              height: 96,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(Paper.sheetRadius),
                border: Border.all(color: p.edge),
              ),
              child: Image.asset('assets/images/logo.png',
                  fit: BoxFit.contain, excludeFromSemantics: true),
            ),
            const SizedBox(height: 18),
            Text('Match HR',
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w700, color: p.ink)),
            const SizedBox(height: 28),
            SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: p.print)),
          ]),
        ),
      ),
    );
  }
}

// =============================================================================
// License-aware wrapper — listens to license status changes and redirects
// =============================================================================

class LicenseGate extends StatelessWidget {
  final Widget child;
  const LicenseGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final license = context.watch<LicenseProvider>();

    switch (license.status) {
      case LicenseStatus.notActivated:
        return const LicenseActivationScreen();
      case LicenseStatus.expired:
        return const LicenseExpiredScreen();
      case LicenseStatus.checking:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case LicenseStatus.active:
      case LicenseStatus.grace:
      case LicenseStatus.networkError:
        return child;
    }
  }
}
