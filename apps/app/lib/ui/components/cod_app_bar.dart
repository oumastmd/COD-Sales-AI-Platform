import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/display_text.dart';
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
                style: context.display(desktop ? CodText.titleLg : CodText.titleSm).copyWith(color: c.text, letterSpacing: desktop ? -0.28 : -0.22),
              ),
            ),
          ),
          for (final action in actions) ...[const SizedBox(width: CodSpace.space2), action],
        ],
      ),
    );
  }
}

/// Scrolling content of a screen (`body`): the prototype's side margins, and a readable maximum width on wide windows.
class CodBody extends StatelessWidget {
  const CodBody({super.key, required this.child, this.padded = true});

  final Widget child;

  /// Without the side margins, for content that draws edge to edge (message threads, boards).
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final desktop = context.isDesktop;
    final padding = !padded
        ? EdgeInsets.zero
        : desktop
        ? const EdgeInsets.fromLTRB(CodSpace.space8, 0, CodSpace.space8, CodSpace.space8)
        : const EdgeInsets.fromLTRB(CodSpace.space4, 0, CodSpace.space4, CodSpace.space6);
    return SingleChildScrollView(
      padding: padding,
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: CodLayout.contentMax), child: child),
      ),
    );
  }
}

/// A screen of the app: [CodAppBar] over a scrolling [CodBody].
class CodScreen extends StatelessWidget {
  const CodScreen({super.key, this.title, this.header, this.leading, this.actions = const [], required this.body});

  /// Plain title in the app bar; use [header] for a custom one (home).
  final String? title;
  final Widget? header;
  final Widget? leading;
  final List<Widget> actions;
  final Widget body;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      header ?? CodAppBar(title: title!, leading: leading, actions: actions),
      Expanded(child: CodBody(child: body)),
    ],
  );
}
