import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_button.dart';
import 'cod_icon.dart';

/// Opens [CodSheet]: a bottom sheet on mobile, a centred 520 px modal on desktop.
Future<T?> showCodSheet<T>(BuildContext context, {required String title, required WidgetBuilder builder}) {
  final c = context.cod;
  if (context.isDesktop) {
    return showDialog<T>(
      context: context,
      barrierColor: c.scrim,
      // `max-height: 88%`, the content scrolls beyond.
      builder: (context) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
          child: CodSheet(title: title, desktop: true, child: builder(context)),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    // Over the tab bar too: the sheet covers the whole screen, like the prototype's.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: c.scrim,
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
    sheetAnimationStyle: AnimationStyle(
      duration: CodMotion.of(context, CodMotion.durationSlow),
      reverseDuration: CodMotion.of(context, CodMotion.durationBase),
      curve: CodMotion.easeEnter,
      reverseCurve: CodMotion.easeExit,
    ),
    builder: (context) => CodSheet(title: title, desktop: false, child: builder(context)),
  );
}

/// Sheet surface (`sheet`): grab handle and 20 px top corners on mobile, modal card on desktop.
class CodSheet extends StatelessWidget {
  const CodSheet({super.key, required this.title, required this.child, this.desktop = false});

  final String title;
  final Widget child;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final radius = desktop
        ? BorderRadius.circular(CodSpace.radiusLg)
        : const BorderRadius.vertical(top: Radius.circular(CodProto.sheetRadius));
    final padding = desktop
        ? const EdgeInsets.fromLTRB(CodSpace.space6, CodSpace.space5, CodSpace.space6, CodSpace.space6)
        : EdgeInsets.fromLTRB(CodSpace.space4, CodSpace.space2, CodSpace.space4, 28 + MediaQuery.viewInsetsOf(context).bottom);
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: desktop ? CodProto.sheetDesktopW : double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surfaceRaised,
          borderRadius: radius,
          boxShadow: CodShadows.level3(context.brightness),
        ),
        // The padding scrolls with the content (`overflow-y: auto` on the sheet itself).
        child: SingleChildScrollView(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!desktop)
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: CodSpace.space3),
                    decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
              // Title and close button on one row, 12 px above the content (`h2.h` + `ibtn`).
              Row(
                children: [
                  Expanded(child: Semantics(header: true, child: Text(title, style: CodText.heading.copyWith(color: c.text)))),
                  const SizedBox(width: CodSpace.space2),
                  CodIconButton(
                    icon: CodIcons.close,
                    semanticLabel: AppLocalizations.of(context).navClose,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
              const SizedBox(height: CodSpace.space3),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
