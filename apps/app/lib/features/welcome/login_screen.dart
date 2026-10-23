import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import 'auth_page.dart';
import 'welcome_state.dart';

/// « Connexion »: the simulated sign-in. The fields come filled in and nothing is checked: « Se connecter » opens the app.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController(text: demoEmail);
  final _password = TextEditingController(text: demoPassword);

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final l = AppLocalizations.of(context);
    context.openTab(AppScreen.home);
    ref.read(codToastProvider.notifier).show(CodToastData(l.loginDone));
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
                CodButton(label: l.loginSubmit, size: CodButtonSize.large, block: true, onPressed: _submit),
                Text(l.loginPowered, textAlign: TextAlign.center, style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
