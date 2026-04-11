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
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light));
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
      child: Consumer<LocaleProvider>(
        builder: (_, localeProvider, __) => MaterialApp(
          title: 'Match HR',
          theme: AppTheme.lightTheme,
          debugShowCheckedModeBanner: false,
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
  late AnimationController _ctrl;
  late Animation<double> _scale, _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        duration: const Duration(milliseconds: 1200), vsync: this);
    _scale = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fade = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
    _ctrl.forward();
    _check();
  }

  Future<void> _check() async {
    await Future.delayed(const Duration(seconds: 2));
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
        transitionDuration: const Duration(milliseconds: 500)));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: Container(
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppTheme.primaryDark, AppTheme.primary])),
            child: Center(
                child: FadeTransition(
                    opacity: _fade,
                    child: ScaleTransition(
                        scale: _scale,
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(24),
                                      boxShadow: [
                                        BoxShadow(
                                            color: AppTheme.primaryDark
                                                .withValues(alpha: 0.35),
                                            blurRadius: 28,
                                            offset: const Offset(0, 10))
                                      ]),
                                  padding: const EdgeInsets.all(12),
                                  child: Image.asset(
                                      'assets/images/logo.png',
                                      fit: BoxFit.contain)),
                              const SizedBox(height: 24),
                              const Text('Match HR',
                                  style: TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: -0.5)),
                              const SizedBox(height: 8),
                              Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 5),
                                  decoration: BoxDecoration(
                                      color: AppTheme.accent.withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: AppTheme.accent
                                              .withValues(alpha: 0.4))),
                                  child: Text('Employee Portal',
                                      style: TextStyle(
                                          fontSize: 13,
                                          color:
                                              Colors.white.withValues(alpha: 0.9),
                                          fontWeight: FontWeight.w600))),
                              const SizedBox(height: 48),
                              SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white.withValues(alpha: 0.6))),
                            ]))))));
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
