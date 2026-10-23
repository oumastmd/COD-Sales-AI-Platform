import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bidi.dart';
import '../../core/value_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/display_text.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_mark.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_section_header.dart';
import 'demo_runner.dart';
import 'demo_state.dart';

/// The runner of the guided demo, reachable from the buttons that start it (sidebar, home, « Plus »).
final demoRunnerProvider = valueProvider<DemoRunner?>(null);

/// Starts the guided demo from its beginning (`startDemo`).
void startDemo(WidgetRef ref) => ref.read(demoRunnerProvider)?.start();

/// Layer that owns the guided demo: the bar at the bottom and, at the end, the closing card, above [child].
class DemoHost extends ConsumerStatefulWidget {
  const DemoHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DemoHost> createState() => _DemoHostState();
}

class _DemoHostState extends ConsumerState<DemoHost> {
  late final DemoRunner _runner = DemoRunner(ref);

  @override
  void initState() {
    super.initState();
    // Providers cannot change while the tree is being built.
    Future.microtask(() {
      if (mounted) ref.read(demoRunnerProvider.notifier).set(_runner);
    });
  }

  @override
  void dispose() {
    _runner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final demo = ref.watch(demoProvider);
    return Stack(
      children: [
        widget.child,
        if (demo != null && !demo.ended) _DemoBar(state: demo, runner: _runner),
        if (demo != null && demo.ended) _DemoEnd(runner: _runner),
      ],
    );
  }
}

/// The bar (`.demo`): chapter, position, caption, pause / next / quit, and the 5 chapter segments.
class _DemoBar extends StatelessWidget {
  const _DemoBar({required this.state, required this.runner});

  final DemoState state;
  final DemoRunner runner;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final desktop = context.isDesktop;
    final chapters = [l.demoChapter1, l.demoChapter2, l.demoChapter3, l.demoChapter4, l.demoChapter5];
    final caption = (desktop ? CodText.body : CodText.label).copyWith(
      fontSize: desktop ? 15 : 14,
      height: desktop ? 21 / 15 : 19 / 14,
      fontWeight: FontWeight.w400,
      color: c.textInverse,
    );
    return PositionedDirectional(
      start: desktop ? null : 10,
      end: desktop ? 24 : 10,
      bottom: desktop ? 20 : 10,
      width: desktop ? 400 : null,
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          container: true,
          label: l.demoGuided,
          child: Container(
            padding: EdgeInsetsDirectional.fromSTEB(desktop ? 16 : 14, desktop ? 12 : 10, desktop ? 8 : 6, desktop ? 12 : 10),
            decoration: BoxDecoration(
              color: c.surfaceInverse,
              borderRadius: BorderRadius.circular(16),
              boxShadow: CodShadows.level3(context.brightness),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Row(
                    children: [
                      Expanded(child: CodOverline(l.demoBarTitle(chapters[state.chapter]), color: c.accent)),
                      Text(
                        context.ltr('${state.chapter + 1} / ${DemoState.chapterCount}'),
                        style: CodText.caption.copyWith(color: c.textInverse.withValues(alpha: 0.8)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: desktop ? 42 : 38),
                        child: Text(state.caption, style: caption),
                      ),
                    ),
                    CodIconButton(
                      icon: state.paused ? CodIcons.play : CodIcons.pause,
                      semanticLabel: state.paused ? l.demoResume : l.demoPause,
                      color: c.textInverse,
                      onPressed: runner.togglePause,
                    ),
                    CodIconButton(icon: CodIcons.skip, semanticLabel: l.demoNext, color: c.textInverse, mirror: true, onPressed: runner.next),
                    CodIconButton(icon: CodIcons.close, semanticLabel: l.demoQuit, color: c.textInverse, onPressed: runner.quit),
                  ],
                ),
                const SizedBox(height: 10 - 4),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Row(
                    children: [
                      for (var i = 0; i < DemoState.chapterCount; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: i <= state.chapter ? c.accent : c.textInverse.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « Fin de la démo »: the closing card, over a scrim; replay or explore freely.
class _DemoEnd extends StatelessWidget {
  const _DemoEnd({required this.runner});

  final DemoRunner runner;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final desktop = context.isDesktop;
    final card = Material(
      type: MaterialType.transparency,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: l.demoEndLabel,
        child: Container(
          width: desktop ? CodProto.sheetDesktopW : double.infinity,
          padding: desktop ? const EdgeInsets.fromLTRB(24, 20, 24, 24) : const EdgeInsets.fromLTRB(16, 8, 16, 28),
          decoration: BoxDecoration(
            color: c.surfaceRaised,
            borderRadius: desktop ? BorderRadius.circular(CodSpace.radiusLg) : const BorderRadius.vertical(top: Radius.circular(CodProto.sheetRadius)),
            boxShadow: CodShadows.level3(context.brightness),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Center(child: CodAppMark(size: 56, semanticLabel: l.appTitle)),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(l.demoEndTitle, textAlign: TextAlign.center, style: context.display(desktop ? CodText.displayLg : CodText.displaySm).copyWith(color: c.text)),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  l.demoEndText(context.ltr('148 DH'), context.ltr('0 DH')),
                  textAlign: TextAlign.center,
                  style: CodText.body.copyWith(color: c.textMuted),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: CodButton(label: l.demoReplay, icon: CodIcons.reset, variant: CodButtonVariant.outline, onPressed: runner.start),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: CodButton(label: l.demoExplore, onPressed: runner.quit)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return Positioned.fill(
      child: Stack(
        children: [
          ModalBarrier(color: c.scrim, dismissible: false),
          desktop ? Center(child: card) : Align(alignment: Alignment.bottomCenter, child: card),
        ],
      ),
    );
  }
}
