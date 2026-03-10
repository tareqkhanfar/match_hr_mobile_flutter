import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../utils/theme.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _apiKeyCtrl = TextEditingController();
  final _apiSecretCtrl = TextEditingController();
  bool _obscure = true;
  bool _useApiKeys = false;

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final l = AppLocalizations.of(context);
    final bool success;
    if (_useApiKeys) {
      success = await auth.loginWithApiKeys(
          _apiKeyCtrl.text.trim(), _apiSecretCtrl.text.trim());
    } else {
      success =
          await auth.login(_userCtrl.text.trim(), _passCtrl.text.trim());
    }
    if (success && mounted) {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()));
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
              child: Text(auth.errorMessage ?? l.t('loginFailed'),
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w500))),
        ]),
        backgroundColor: AppTheme.error,
        duration: const Duration(seconds: 3),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final l = AppLocalizations.of(context);
    final locale = context.watch<LocaleProvider>();
    final loading = auth.status == AuthStatus.loading;
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 600;

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppTheme.primaryDark, AppTheme.primary],
              ),
            ),
          ),
          // Bottom green wave decoration
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: size.height * 0.35,
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.08),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(60),
                  topRight: Radius.circular(60),
                ),
              ),
            ),
          ),
          // Content
          SafeArea(
            child: Column(
              children: [
                // Language toggle
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Align(
                    alignment: locale.isArabic
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => locale.toggle(),
                      icon: const Icon(Icons.language,
                          color: Colors.white70, size: 16),
                      label: Text(l.t('language'),
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                        horizontal: isWide ? size.width * 0.2 : 20,
                        vertical: 8),
                    child: Column(children: [
                      const SizedBox(height: 16),
                      // Logo area
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryDark
                                  .withValues(alpha: 0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            )
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.precision_manufacturing_rounded,
                            size: 44,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l.t('appName'),
                        style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: AppTheme.accent.withValues(alpha: 0.4)),
                        ),
                        child: Text(l.t('appTagline'),
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.9),
                                fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(height: 32),
                      // Login Card
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  Colors.black.withValues(alpha: 0.12),
                              blurRadius: 32,
                              offset: const Offset(0, 12),
                            )
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Form(
                            key: _formKey,
                            child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  Row(children: [
                                    Container(
                                      width: 4,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: AppTheme.accent,
                                        borderRadius:
                                            BorderRadius.circular(2),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(l.t('signIn'),
                                        style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textPrimary)),
                                  ]),
                                  const SizedBox(height: 6),
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(start: 14),
                                    child: Text(l.t('signInDescription'),
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary)),
                                  ),
                                  const SizedBox(height: 20),
                                  // Auth mode selector
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surface,
                                      borderRadius:
                                          BorderRadius.circular(12),
                                    ),
                                    child: Row(children: [
                                      Expanded(
                                          child: _modeBtn(
                                              l.t('passwordAuth'),
                                              !_useApiKeys,
                                              () => setState(() =>
                                                  _useApiKeys = false))),
                                      Expanded(
                                          child: _modeBtn(
                                              l.t('apiKeyAuth'),
                                              _useApiKeys,
                                              () => setState(() =>
                                                  _useApiKeys = true))),
                                    ]),
                                  ),
                                  const SizedBox(height: 20),
                                  if (!_useApiKeys) ...[
                                    TextFormField(
                                      controller: _userCtrl,
                                      keyboardType:
                                          TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      decoration: InputDecoration(
                                        labelText: l.t('username'),
                                        prefixIcon: const Icon(
                                            Icons.person_outline,
                                            color: AppTheme.primary),
                                      ),
                                      validator: (v) =>
                                          v == null || v.isEmpty
                                              ? l.t('required')
                                              : null,
                                    ),
                                    const SizedBox(height: 14),
                                    TextFormField(
                                      controller: _passCtrl,
                                      obscureText: _obscure,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) =>
                                          _handleLogin(),
                                      decoration: InputDecoration(
                                        labelText: l.t('password'),
                                        prefixIcon: const Icon(
                                            Icons.lock_outline,
                                            color: AppTheme.primary),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscure
                                                ? Icons
                                                    .visibility_off_outlined
                                                : Icons
                                                    .visibility_outlined,
                                            color: AppTheme.textSecondary,
                                          ),
                                          onPressed: () => setState(
                                              () => _obscure = !_obscure),
                                        ),
                                      ),
                                      validator: (v) =>
                                          v == null || v.isEmpty
                                              ? l.t('required')
                                              : null,
                                    ),
                                  ] else ...[
                                    TextFormField(
                                      controller: _apiKeyCtrl,
                                      textInputAction: TextInputAction.next,
                                      decoration: InputDecoration(
                                        labelText: l.t('apiKey'),
                                        prefixIcon: const Icon(
                                            Icons.key_outlined,
                                            color: AppTheme.primary),
                                      ),
                                      validator: (v) =>
                                          v == null || v.isEmpty
                                              ? l.t('required')
                                              : null,
                                    ),
                                    const SizedBox(height: 14),
                                    TextFormField(
                                      controller: _apiSecretCtrl,
                                      obscureText: true,
                                      decoration: InputDecoration(
                                        labelText: l.t('apiSecret'),
                                        prefixIcon: const Icon(
                                            Icons.vpn_key_outlined,
                                            color: AppTheme.primary),
                                      ),
                                      validator: (v) =>
                                          v == null || v.isEmpty
                                              ? l.t('required')
                                              : null,
                                    ),
                                  ],
                                  const SizedBox(height: 24),
                                  // Sign In button
                                  SizedBox(
                                    height: 52,
                                    child: ElevatedButton(
                                      onPressed:
                                          loading ? null : _handleLogin,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.primary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      child: loading
                                          ? const SizedBox(
                                              height: 22,
                                              width: 22,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  color: Colors.white))
                                          : Text(l.t('connectSignIn'),
                                              style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700)),
                                    ),
                                  ),
                                ]),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(l.t('poweredByErpNext'),
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 11)),
                      const SizedBox(height: 16),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeBtn(String label, bool selected, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: selected
                ? [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2))
                  ]
                : [],
          ),
          child: Center(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: selected
                          ? AppTheme.primary
                          : AppTheme.textSecondary))),
        ),
      );
}
