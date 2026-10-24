import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../data/providers.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_icon.dart';
import 'cod_progress_bar.dart';
import 'cod_pressable.dart';

@immutable
class CodToastData {
  const CodToastData(this.text, {this.actionLabel, this.onAction, this.countdown = false});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Shows the 5 s undo bar (order validation); the toast then stays exactly 5 s.
  final bool countdown;

  Duration get duration => countdown ? const Duration(seconds: 5) : const Duration(milliseconds: 3800);
}

/// One toast at a time; a new one replaces the current one.
class CodToastController extends Notifier<CodToastData?> {
  Timer? _timer;

  @override
  CodToastData? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void show(CodToastData toast) {
    _timer?.cancel();
    state = toast;
    _timer = Timer(toast.duration, dismiss);
  }

  void dismiss() {
    _timer?.cancel();
    state = null;
  }

  void runAction() {
    final action = state?.onAction;
    dismiss();
    action?.call();
  }
}

final codToastProvider = NotifierProvider<CodToastController, CodToastData?>(CodToastController.new);

/// Layer that displays the current toast above [child]: bottom of the screen on mobile
/// (above the bottom bar), bottom end corner on desktop.
class CodToastHost extends ConsumerWidget {
  const CodToastHost({super.key, required this.child});

  final Widget child;

  static const double _mobileBottom = 92;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toast = ref.watch(codToastProvider);
    final desktop = context.isDesktop;
    // Above the demo bar while it is on screen (`.demo-on .toast`).
    final demo = ref.watch(demoBarVisibleProvider);
    return Stack(
      children: [
        child,
        // Waiting for the server: a bar along the top, so a slow action never looks like a button that does nothing.
        PositionedDirectional(start: 0, end: 0, top: 0, child: CodProgressBar(pending: ref.watch(apiPendingProvider))),
        PositionedDirectional(
          start: desktop ? null : CodSpace.space4,
          end: desktop ? CodSpace.space8 : CodSpace.space4,
          bottom: demo ? (desktop ? 120 : 150) : (desktop ? CodSpace.space8 : _mobileBottom),
          width: desktop ? CodProto.toastDesktopW : null,
          // The host sits above the navigator, outside any Material: without it, text gets the debug underline.
          child: Material(
            type: MaterialType.transparency,
            child: AnimatedSwitcher(
              duration: CodMotion.of(context, CodMotion.durationSlow),
              switchInCurve: CodMotion.easeSpring,
              switchOutCurve: CodMotion.easeExit,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(animation),
                  child: child,
                ),
              ),
              child: toast == null
                  ? const SizedBox.shrink()
                  : CodToast(
                      key: ObjectKey(toast),
                      data: toast,
                      onAction: ref.read(codToastProvider.notifier).runAction,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Toast surface (`toast`): inverse colours, check icon, optional underlined action and undo countdown bar.
class CodToast extends StatelessWidget {
  const CodToast({super.key, required this.data, this.onAction});

  final CodToastData data;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final radius = BorderRadius.circular(CodProto.toastRadius);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surfaceInverse,
          borderRadius: radius,
          boxShadow: CodShadows.level3(context.brightness),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(CodSpace.space4, CodSpace.space2, CodSpace.space2, CodSpace.space2),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: CodSize.touchTarget),
                child: Row(
                  children: [
                    CodIcon(CodIcons.check, color: c.textInverse),
                    const SizedBox(width: CodSpace.space2),
                    Expanded(
                      child: Text(
                        data.text,
                        style: CodText.label.copyWith(fontWeight: FontWeight.w500, color: c.textInverse),
                      ),
                    ),
                    if (data.actionLabel != null) ...[
                      const SizedBox(width: CodSpace.space2),
                      _ToastAction(label: data.actionLabel!, onTap: onAction, color: c.textInverse),
                    ],
                  ],
                ),
              ),
            ),
            if (data.countdown)
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: 0,
                child: _Countdown(duration: data.duration, color: c.accent),
              ),
          ],
        ),
      ),
    );
  }
}

class _ToastAction extends StatelessWidget {
  const _ToastAction({required this.label, required this.onTap, required this.color});

  final String label;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(CodSpace.radiusMd);
    return CodPressable(
      onTap: onTap,
      borderRadius: radius,
      builder: (context, state) => Container(
        constraints: const BoxConstraints(minHeight: CodSize.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3),
        alignment: Alignment.center,
        child: Text(
          label,
          style: CodText.label.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
            decoration: TextDecoration.underline,
            decorationColor: color,
          ),
        ),
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.duration, required this.color});

  final Duration duration;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: duration,
        builder: (context, value, _) => FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: value,
          child: Container(height: 3, color: color),
        ),
      );
}
