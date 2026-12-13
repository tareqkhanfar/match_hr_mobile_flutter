import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../main.dart' show SplashScreen;
import '../providers/license_provider.dart';
import '../services/erpnext_api_service.dart';
import '../utils/theme.dart';
import '../widgets/paper.dart';
import 'login_screen.dart';

/// Logo and app name above the sheet, shared by both licence screens.
class _Masthead extends StatelessWidget {
  const _Masthead();
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    return Row(children: [
      Container(
        width: 56,
        height: 56,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Paper.sheetRadius),
          border: Border.all(color: p.edge),
        ),
        child: Image.asset('assets/images/logo.png',
            fit: BoxFit.contain, excludeFromSemantics: true),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.t('appName'),
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: p.ink)),
          Text(l.t('appTagline'), style: TextStyle(fontSize: 14, color: p.muted)),
        ]),
      ),
    ]);
  }
}

/// Error note with a red rule at the start edge.
class _ErrorNote extends StatelessWidget {
  final String title;
  final String? detail;
  const _ErrorNote({required this.title, this.detail});
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 10, 8),
        decoration: BoxDecoration(
          color: p.reject.withValues(alpha: .07),
          border: BorderDirectional(start: BorderSide(color: p.reject, width: 3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600, color: p.reject)),
          if (detail != null && detail!.isNotEmpty && detail != title)
            Text(detail!, style: TextStyle(fontSize: 13, color: p.muted)),
        ]),
      ),
    );
  }
}

// =============================================================================
// License Activation Screen — shown on first launch (no license stored)
// =============================================================================

class LicenseActivationScreen extends StatefulWidget {
  const LicenseActivationScreen({super.key});
  @override
  State<LicenseActivationScreen> createState() =>
      _LicenseActivationScreenState();
}

class _LicenseActivationScreenState extends State<LicenseActivationScreen>
    with SingleTickerProviderStateMixin {
  final _codeController = TextEditingController();
  final _focusNode = FocusNode();
  bool _loading = false;
  late final AnimationController _shakeCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360));

  @override
  void dispose() {
    _codeController.dispose();
    _focusNode.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _shake() {
    HapticFeedback.mediumImpact();
    if (MediaQuery.of(context).disableAnimations) return;
    _shakeCtrl.forward(from: 0);
  }

  Future<void> _activate() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      _shake();
      _focusNode.requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final license = context.read<LicenseProvider>();
    final ok = await license.activate(code);
    if (!mounted) return;
    setState(() => _loading = false);
    if (!ok) {
      _shake();
      return;
    }
    final erpUrl = license.erpSiteUrl;
    if (erpUrl.isNotEmpty) ErpNextApiService().setBaseUrl(erpUrl);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  String _friendlyErrorCode(String code, AppLocalizations l) {
    switch (code) {
      case 'CHECKSUM_FAILED':
        return l.t('licenseErrChecksum');
      case 'BAD_FORMAT':
        return l.t('licenseErrBadFormat');
      case 'INVALID_CODE':
        return l.t('licenseErrInvalidCode');
      case 'APP_MISMATCH':
        return l.t('licenseErrAppMismatch');
      case 'DEVICE_LIMIT':
        return l.t('licenseErrDeviceLimit');
      case 'NETWORK_ERROR':
        return l.t('licenseErrNetwork');
      default:
        return l.t('licenseErrInvalid');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final license = context.watch<LicenseProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Masthead(),
                    const SizedBox(height: 24),
                    PaperSheet(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SheetHeader(l.t('licenseActivation'), size: 21),
                            const SizedBox(height: 6),
                            Text(l.t('licenseEnterCodeSub'),
                                style: TextStyle(fontSize: 14, color: p.muted)),
                            const SizedBox(height: 18),
                            PrintLabel(l.t('licenseEnterCode')),
                            const SizedBox(height: 4),
                            AnimatedBuilder(
                              animation: _shakeCtrl,
                              builder: (_, child) {
                                final t = _shakeCtrl.value;
                                final dx = t == 0 || t == 1
                                    ? 0.0
                                    : 8 * (1 - t) * ((t * 8).floor().isEven ? 1 : -1);
                                return Transform.translate(
                                    offset: Offset(dx, 0), child: child);
                              },
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: TextField(
                                  controller: _codeController,
                                  focusNode: _focusNode,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  textInputAction: TextInputAction.go,
                                  style: Paper.stamp(size: 17, color: p.stamp)
                                      .copyWith(letterSpacing: 1),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                        RegExp(r'[A-Za-z0-9\-]')),
                                    UpperCaseTextFormatter(),
                                  ],
                                  decoration: InputDecoration(
                                    hintText: 'MTCH-XXXX-XXXX-…',
                                    hintStyle: Paper.stamp(size: 16, color: p.faint),
                                  ),
                                  onSubmitted: (_) => _activate(),
                                ),
                              ),
                            ),
                            if (license.errorMessage.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              _ErrorNote(
                                title: license.errorCode.isNotEmpty
                                    ? _friendlyErrorCode(license.errorCode, l)
                                    : license.errorMessage,
                                detail: license.errorMessage,
                              ),
                            ],
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: _loading ? null : _activate,
                              child: _loading
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2.5, color: p.sheet))
                                  : Text(l.t('licenseActivateBtn')),
                            ),
                          ]),
                    ),
                    const SizedBox(height: 16),
                    Text(l.t('licenseContactSupport'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: p.muted)),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// License Expired Screen
// =============================================================================

class LicenseExpiredScreen extends StatefulWidget {
  const LicenseExpiredScreen({super.key});
  @override
  State<LicenseExpiredScreen> createState() => _LicenseExpiredScreenState();
}

class _LicenseExpiredScreenState extends State<LicenseExpiredScreen> {
  bool _busy = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    final license = context.read<LicenseProvider>();
    await license.init();
    if (!mounted) return;
    setState(() => _busy = false);
    if (license.status != LicenseStatus.expired &&
        license.status != LicenseStatus.notActivated) {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const SplashScreen()));
    }
  }

  Future<void> _enterNew() async {
    await context.read<LicenseProvider>().deactivate();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LicenseActivationScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final license = context.watch<LicenseProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Masthead(),
                    const SizedBox(height: 24),
                    PaperSheet(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SheetHeader(l.t('licenseExpiredTitle'),
                                size: 21,
                                trailing: InkStamp(l.t('tc.sExpired'),
                                    color: p.reject, tilt: -4, fontSize: 12)),
                            const SizedBox(height: 10),
                            Text(l.t('licenseExpiredMsg'),
                                style: TextStyle(
                                    fontSize: 15, height: 1.5, color: p.ink)),
                            if (license.errorMessage.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              _ErrorNote(title: license.errorMessage),
                            ],
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: _busy ? null : _retry,
                              child: _busy
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2.5, color: p.sheet))
                                  : Text(l.t('licenseRetry')),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: _busy ? null : _enterNew,
                              child: Text(l.t('licenseEnterNew')),
                            ),
                          ]),
                    ),
                    const SizedBox(height: 16),
                    Text(l.t('licenseContactSupport'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: p.muted)),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Helpers
// =============================================================================

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
