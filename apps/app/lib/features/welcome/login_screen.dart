import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config.dart';
import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/display_text.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_mark.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';
import '../../data/auth/auth_repository.dart';
import '../../data/providers.dart';
import 'auth_page.dart';
import 'welcome_state.dart';

/// « Connexion »: the simulated sign-in. The fields come filled in and nothing is checked: « Se connecter » opens the app.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final _live = ref.read(appConfigProvider).isLive;
  // The demo pre-fills the simulated account; the real sign-in starts empty.
  late final _email = TextEditingController(text: _live ? '' : demoEmail);
  late final _password = TextEditingController(text: _live ? '' : demoPassword);
  bool _busy = false;
  AuthFailureKind? _failure;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (!_live) {
      context.openTab(AppScreen.home);
      ref.read(codToastProvider.notifier).show(CodToastData(l.loginDone));
      return;
    }
    if (_busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      // The router opens the app as soon as the session exists.
      await ref.read(authRepositoryProvider).signIn(_email.text, _password.text);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _failure = e.kind);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final desktop = context.isDesktop;
    return AuthPage(
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(CodSpace.space6, 48, CodSpace.space6, CodSpace.space6),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight - 48 - CodSpace.space6),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 28,
                      children: [
                        Align(alignment: AlignmentDirectional.centerStart, child: CodAppMark(size: 56, semanticLabel: l.appTitle)),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: CodSpace.space2,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(l.loginTitle, style: context.display(desktop ? CodText.displayLg : CodText.displaySm).copyWith(color: c.text)),
                            ),
                            Text(l.loginSubtitle, style: CodText.body.copyWith(color: c.textMuted)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: CodSpace.space4,
                          children: [
                            CodTextField(label: l.loginEmail, controller: _email, keyboardType: TextInputType.emailAddress),
                            CodTextField(label: l.loginPassword, controller: _password, obscureText: true, onSubmitted: (_) => _submit()),
                            if (_failure != null)
                              Text(
                                switch (_failure!) {
                                  AuthFailureKind.invalidCredentials => l.loginErrorCredentials,
                                  AuthFailureKind.offline => l.loginErrorOffline,
                                  AuthFailureKind.noShop => l.loginErrorNoShop,
                                  AuthFailureKind.other => l.loginErrorOther,
                                },
                                style: CodText.body.copyWith(color: c.danger),
                              ),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: CodButton(label: l.loginForgot, variant: CodButtonVariant.ghost, horizontalPadding: 0, onPressed: () {}),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(CodSpace.space6, 0, CodSpace.space6, CodSpace.space8),
            child: Column(
              spacing: CodSpace.space3,
              children: [
                CodButton(label: l.loginSubmit, size: CodButtonSize.large, block: true, loading: _busy, onPressed: _submit),
                Text(l.loginPowered, textAlign: TextAlign.center, style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
