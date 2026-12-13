import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paper.dart';
import 'home_screen.dart';

/// Sign in: one printed card on the desk with the logo, two fields and a
/// filled button. No gradient, no floating card.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final l = AppLocalizations.of(context);
    final success =
        await auth.login(_userCtrl.text.trim(), _passCtrl.text.trim());
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()));
    } else {
      AppSnackBar.error(context, auth.errorMessage ?? l.t('loginFailed'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final l = AppLocalizations.of(context);
    final locale = context.watch<LocaleProvider>();
    final p = Paper.of(context);
    final loading = auth.status == AuthStatus.loading;

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: TextButton(
                onPressed: locale.toggle,
                child: Text(l.t('language')),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Container(
                            width: 56,
                            height: 56,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius:
                                  BorderRadius.circular(Paper.sheetRadius),
                              border: Border.all(color: p.edge),
                            ),
                            child: Image.asset('assets/images/logo.png',
                                fit: BoxFit.contain, excludeFromSemantics: true),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(l.t('appName'),
                                        style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w700,
                                            height: 1.25,
                                            color: p.ink)),
                                  ),
                                  Text(l.t('appTagline'),
                                      style: TextStyle(
                                          fontSize: 14, color: p.muted)),
                                ]),
                          ),
                        ]),
                        const SizedBox(height: 24),
                        PaperSheet(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                          child: AutofillGroup(
                            child: Form(
                              key: _formKey,
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SheetHeader(l.t('signIn'), size: 21),
                                    const SizedBox(height: 6),
                                    Text(l.t('signInDescription'),
                                        style: TextStyle(
                                            fontSize: 14, color: p.muted)),
                                    const SizedBox(height: 18),
                                    TextFormField(
                                      controller: _userCtrl,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autocorrect: false,
                                      autofillHints: const [
                                        AutofillHints.username,
                                        AutofillHints.email
                                      ],
                                      decoration: InputDecoration(
                                          labelText: l.t('username')),
                                      validator: (v) =>
                                          v == null || v.trim().isEmpty
                                              ? l.t('required')
                                              : null,
                                    ),
                                    const SizedBox(height: 14),
                                    TextFormField(
                                      controller: _passCtrl,
                                      obscureText: _obscure,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [
                                        AutofillHints.password
                                      ],
                                      onFieldSubmitted: (_) => _handleLogin(),
                                      decoration: InputDecoration(
                                        labelText: l.t('password'),
                                        suffixIcon: IconButton(
                                          tooltip: l.t(_obscure
                                              ? 'tc.showPassword'
                                              : 'tc.hidePassword'),
                                          icon: Icon(
                                              _obscure
                                                  ? Icons
                                                      .visibility_off_outlined
                                                  : Icons.visibility_outlined,
                                              color: p.muted),
                                          onPressed: () => setState(
                                              () => _obscure = !_obscure),
                                        ),
                                      ),
                                      validator: (v) => v == null || v.isEmpty
                                          ? l.t('required')
                                          : null,
                                    ),
                                    const SizedBox(height: 24),
                                    FilledButton(
                                      onPressed: loading ? null : _handleLogin,
                                      child: loading
                                          ? SizedBox(
                                              height: 22,
                                              width: 22,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  color: p.sheet))
                                          : Text(l.t('connectSignIn')),
                                    ),
                                  ]),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(l.t('poweredBy'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: p.muted, fontSize: 12)),
                      ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
