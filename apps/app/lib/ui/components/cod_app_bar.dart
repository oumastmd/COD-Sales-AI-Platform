import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_button.dart';
import 'cod_icon.dart';

/// Screen header (`appbar`): back arrow when there is a screen to return to, Newsreader title, actions.
class CodAppBar extends StatelessWidget {
  const CodAppBar({super.key, required this.title, this.leading, this.actions = const [], this.showBack = true});

  final String title;

  /// Replaces the back arrow (a close button on « Validation »…).
  final Widget? leading;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final desktop = context.isDesktop;
    final router = GoRouter.maybeOf(context);
    final back = showBack && router != null && router.canPop()
        ? CodIconButton(icon: CodIcons.chevronLeft, semanticLabel: AppLocalizations.of(context).navBack, onPressed: () => context.pop())
        : null;
    final start = leading ?? back;
    return Container(
      constraints: const BoxConstraints(minHeight: CodProto.appbarMinH),
      padding: desktop
          ? const EdgeInsetsDirectional.fromSTEB(CodSpace.space8, CodSpace.space6, CodSpace.space8, CodSpace.space3)
          : const EdgeInsetsDirectional.fromSTEB(CodSpace.space4, CodSpace.space3, CodSpace.space4, CodSpace.space2),
      child: Row(
        children: [
          if (start != null) ...[start, const SizedBox(width: CodSpace.space2)],
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (desktop ? CodText.titleLg : CodText.titleSm).copyWith(color: c.text, letterSpacing: desktop ? -0.28 : -0.22),
              ),
            ),
          ),
          for (final action in actions) ...[const SizedBox(width: CodSpace.space2), action],
        ],
      ),
    );
  }
}

/// A screen of the app: [CodAppBar] over a scrolling body with the prototype's margins (`body`).
class CodScreen extends StatelessWidget {
  const CodScreen({super.key, required this.title, this.leading, this.actions = const [], required this.body});

  final String title;
  final Widget? leading;
  final List<Widget> actions;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final desktop = context.isDesktop;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(title: title, leading: leading, actions: actions),
        Expanded(
          child: SingleChildScrollView(
            padding: desktop
                ? const EdgeInsets.fromLTRB(CodSpace.space8, 0, CodSpace.space8, CodSpace.space8)
                : const EdgeInsets.fromLTRB(CodSpace.space4, 0, CodSpace.space4, CodSpace.space6),
            child: body,
          ),
        ),
      ],
    );
  }
}
